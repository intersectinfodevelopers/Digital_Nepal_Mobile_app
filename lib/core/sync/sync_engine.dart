import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../data/datasources/remote/remote_api.dart';
import '../../data/dto/api_dtos.dart';
import '../../features/citizen/data/datasources/citizen_local_datasource.dart';
import '../constants/enums.dart';
import '../database/app_database.dart';
import '../database/db_constants.dart';
import '../di/injection.dart';
import 'connectivity_monitor.dart';
import 'models/sync_batch.dart';

/// Pushes pending offline registrations through `RemoteApi.submitBatch` and
/// keeps the UI informed (doc §7.3 / brief §9).
///
/// Idempotency (brief Critical #3): the batch UUID is generated once,
/// **persisted before the first transmission attempt** (meta table + stamped
/// on each record's pending_batch_id), and reused verbatim on every retry.
/// The server acknowledges an already-processed UUID with
/// `already_processed=true`, so a timeout-after-processing can never
/// double-submit. The UUID is cleared only after a confirmed terminal status.
///
/// Flow (§9.2): assemble batch → submit → poll batch status until COMPLETED →
/// apply per-record results (accepted → synced; version mismatch → conflict,
/// kept on-device for Local Body review).
///
/// Triggers: automatically whenever [ConnectivityMonitor] reports the device
/// back online, or manually via [syncNow] (dashboard "Force sync").
class SyncEngine extends ChangeNotifier {
  SyncEngine._() {
    _connectivitySub = ConnectivityMonitor.instance.changes.listen((online) {
      if (online) syncNow();
    });
  }

  static final SyncEngine instance = SyncEngine._();

  final AppDatabase _database = AppDatabase.instance;
  final CitizenLocalDatasource _local = CitizenLocalDatasource();
  StreamSubscription<bool>? _connectivitySub;

  RemoteApi get _api => getIt<RemoteApi>();

  SyncStatus _status = SyncStatus.idle;
  SyncStatus get status => _status;

  String? _lastError;
  String? get lastError => _lastError;

  int _lastConflictCount = 0;
  int get lastConflictCount => _lastConflictCount;

  /// Records other layers changed the queue (new registration saved, etc.) —
  /// lets listeners (dashboard, queue screen) re-query counts.
  void notifyQueueChanged() => notifyListeners();

  Future<DateTime?> lastSyncedAt() async {
    final raw = await _database.readMeta(DbConstants.metaLastSyncedAt);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  /// Runs one sync pass. Returns null when there was nothing to sync.
  Future<SyncBatchResult?> syncNow() async {
    if (_status == SyncStatus.syncing) return null;

    final db = await _database.db;
    final pending = await db.query(
      DbConstants.citizen,
      where: "sync_status IN ('pending', 'failed')",
      orderBy: 'created_at ASC',
    );
    if (pending.isEmpty) return null;

    _setStatus(SyncStatus.syncing);

    // Reuse the persisted batch UUID if a previous attempt didn't confirm.
    var batchId = await _database.readMeta(DbConstants.metaActiveBatchId);
    if (batchId == null) {
      batchId = const Uuid().v4();
      await _database.writeMeta(DbConstants.metaActiveBatchId, batchId);
    }
    // Stamp the batch on every queued record (retries reuse the same set).
    final batch = db.batch();
    for (final row in pending) {
      batch.update(DbConstants.citizen, {'pending_batch_id': batchId},
          where: 'id = ?', whereArgs: [row['id']]);
    }
    await batch.commit(noResult: true);

    final deviceId = await _database.deviceId();
    try {
      final records = <SyncRecord>[];
      for (final row in pending) {
        final data = await _local.payloadFor(row['id'] as String);
        records.add(SyncRecord(
          localRecordId: (row['local_record_id'] as String?) ?? '',
          versionNumber: (row['version_number'] as int?) ?? 0,
          data: data ?? row.cast<String, dynamic>(),
        ));
      }

      final submit = await _api.submitBatch(SyncBatchRequest(
        batchId: batchId,
        deviceId: deviceId,
        submittedBy: records.isNotEmpty
            ? (pending.first['created_by'] as String? ?? deviceId)
            : deviceId,
        records: records,
      ));

      final status = await _pollUntilTerminal(batchId);
      if (status.status == SyncBatchStatus.failed) {
        throw Exception(status.errorMessage ?? 'Batch processing failed');
      }

      final now = DateTime.now().toIso8601String();
      var succeeded = 0;
      var conflicts = 0;
      final apply = db.batch();
      for (final row in pending) {
        final localId = row['local_record_id'] as String?;
        final result = status.results
            .where((r) => r.localRecordId == localId)
            .firstOrNull;
        // An already-processed retry may return no per-record results —
        // the earlier submission succeeded, so treat records as accepted.
        if (result == null && !submit.alreadyProcessed) continue;

        if (result != null && result.isConflict) {
          conflicts++;
          apply.update(
            DbConstants.citizen,
            {'sync_status': 'conflict', 'last_error': null},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        } else {
          succeeded++;
          apply.update(
            DbConstants.citizen,
            {
              'sync_status': 'synced',
              'version_number': result?.newVersionNumber ??
                  ((row['version_number'] as int? ?? 0) + 1),
              'last_synced_at': now,
              'last_error': null,
              'pending_batch_id': null,
            },
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
      }
      await apply.commit(noResult: true);
      await _database.deleteMeta(DbConstants.metaActiveBatchId);
      await _database.writeMeta(DbConstants.metaLastSyncedAt, now);

      _lastError = null;
      _lastConflictCount = conflicts;
      _setStatus(SyncStatus.completed);
      return SyncBatchResult(
        batchId: batchId,
        submitted: pending.length,
        succeeded: succeeded,
        failed: pending.length - succeeded - conflicts,
        conflicts: conflicts,
      );
    } catch (e) {
      // Keep the batch UUID — the retry must reuse it (idempotency).
      final failedBatch = db.batch();
      for (final row in pending) {
        failedBatch.update(
          DbConstants.citizen,
          {
            'sync_status': 'failed',
            'retry_count': ((row['retry_count'] as int?) ?? 0) + 1,
            'last_error': e.toString(),
          },
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
      await failedBatch.commit(noResult: true);

      _lastError = e.toString();
      _setStatus(SyncStatus.failed);
      return SyncBatchResult(
        batchId: batchId,
        submitted: pending.length,
        succeeded: 0,
        failed: pending.length,
      );
    }
  }

  /// Polls GET /sync/batch/{id}/status until the server leaves PROCESSING.
  Future<SyncBatchStatusDto> _pollUntilTerminal(String batchId) async {
    for (var attempt = 0; attempt < 30; attempt++) {
      final status = await _api.getBatchStatus(batchId);
      if (status.status != SyncBatchStatus.processing) return status;
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    throw TimeoutException('Sync batch $batchId still processing');
  }

  void _setStatus(SyncStatus status) {
    _status = status;
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
