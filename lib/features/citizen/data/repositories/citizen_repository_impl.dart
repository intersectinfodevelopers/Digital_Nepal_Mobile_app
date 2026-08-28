import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/db_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/session/session_manager.dart';
import '../../../../core/sync/connectivity_monitor.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../domain/entities/registration_draft.dart';
import '../../domain/repositories/citizen_repository.dart';
import '../datasources/citizen_local_datasource.dart';
import '../models/registration_payload_mapper.dart';

/// Offline-first write path (doc §7.2 / brief §1):
///  1. duplicate soft-check on citizenship number and NID (hard stop),
///  2. citizen + satellites written locally in one transaction with
///     sync_status='pending' — the UI never blocks on the network,
///  3. when online, one sync pass runs immediately; if the record was
///     accepted the outcome reads "synced", otherwise it stays queued.
class CitizenRepositoryImpl implements CitizenRepository {
  CitizenRepositoryImpl({
    CitizenLocalDatasource? local,
    RegistrationPayloadMapper mapper = const RegistrationPayloadMapper(),
    ConnectivityMonitor? connectivity,
    SessionManager? session,
  })  : _local = local ?? CitizenLocalDatasource(),
        _mapper = mapper,
        _connectivity = connectivity ?? ConnectivityMonitor.instance,
        _session = session ??
            (getIt.isRegistered<SessionManager>()
                ? getIt<SessionManager>()
                : SessionManager());

  final CitizenLocalDatasource _local;
  final RegistrationPayloadMapper _mapper;
  final ConnectivityMonitor _connectivity;
  final SessionManager _session;

  @override
  Future<SubmissionOutcome> registerCitizen(RegistrationDraft draft) async {
    final norm = draft.identity.citizenshipNoNorm;
    if (await _local.citizenshipNoExists(norm)) {
      throw const DuplicateRecordException();
    }
    if (draft.identity.nid.isNotEmpty &&
        await _local.nidExists(draft.identity.nid)) {
      throw const DuplicateRecordException(
          'A citizen with this National ID already exists.');
    }

    final bool online = await _connectivity.checkNow();
    final localRecordId = const Uuid().v4();
    final deviceId = await AppDatabase.instance.deviceId();
    final payload = _mapper.toPayload(
      draft,
      localRecordId: localRecordId,
      deviceId: deviceId,
      online: online,
    );

    final user = _session.currentUser;
    final citizenId = await _local.saveRegistration(
      payload: payload,
      createdBy: user?.id,
      wardId: user?.wardId,
    );
    SyncEngine.instance.notifyQueueChanged();

    if (online) {
      await SyncEngine.instance.syncNow();
      if (await _isSynced(citizenId)) return SubmissionOutcome.syncedOnline;
    }
    return SubmissionOutcome.queuedOffline;
  }

  Future<bool> _isSynced(String citizenId) async {
    final db = await AppDatabase.instance.db;
    final rows = await db.query(DbConstants.citizen,
        columns: ['sync_status'],
        where: 'id = ?',
        whereArgs: [citizenId],
        limit: 1);
    return rows.isNotEmpty && rows.first['sync_status'] == 'synced';
  }
}
