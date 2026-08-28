import 'dart:convert';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/db_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../data/datasources/local/citizen_writer.dart';

/// One locally stored registration, as shown in queue/activity lists.
class LocalCitizenRecord {
  const LocalCitizenRecord({
    required this.localRecordId,
    required this.nameEn,
    required this.citizenshipNoNorm,
    required this.syncStatus,
    required this.createdAt,
    this.citizenId,
    this.lastError,
    this.retryCount = 0,
  });

  final String localRecordId;
  final String nameEn;
  final String citizenshipNoNorm;
  final String syncStatus; // pending / synced / conflict / failed
  final DateTime createdAt;
  final String? citizenId;
  final String? lastError;
  final int retryCount;

  factory LocalCitizenRecord.fromRow(Map<String, Object?> row) {
    return LocalCitizenRecord(
      localRecordId: (row['local_record_id'] as String?) ?? '',
      nameEn: (row['name_en'] as String?) ?? '',
      citizenshipNoNorm: (row['citizenship_no_norm'] as String?) ?? '',
      syncStatus: row['sync_status'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      citizenId: row['id'] as String?,
      lastError: row['last_error'] as String?,
      retryCount: (row['retry_count'] as int?) ?? 0,
    );
  }
}

/// Aggregate counters for the offline dashboard stat cards.
class LocalQueueStats {
  const LocalQueueStats({
    required this.registrationsToday,
    required this.pendingSync,
    required this.totalRecords,
    this.conflicts = 0,
  });

  final int registrationsToday;
  final int pendingSync;
  final int totalRecords;
  final int conflicts;
}

/// sqflite persistence for registrations (doc §4.2: written locally with
/// sync_status=pending). v2: the flat `citizen` table + satellites replace
/// the old payload-JSON blob; [CitizenWriter] does the relational write so
/// the offline save and the mock server never drift on field mapping.
class CitizenLocalDatasource {
  CitizenLocalDatasource({
    AppDatabase? database,
    CitizenWriter writer = const CitizenWriter(),
  })  : _database = database ?? AppDatabase.instance,
        _writer = writer;

  final AppDatabase _database;
  final CitizenWriter _writer;

  /// Writes citizen + all captured satellites in ONE transaction (§10.2),
  /// sync_status `pending`, version 0 (new). Returns the local citizen id.
  Future<String> saveRegistration({
    required Map<String, dynamic> payload,
    String? createdBy,
    String? wardId,
  }) async {
    final db = await _database.db;
    return db.transaction((txn) async {
      // Hard duplicate stop inside the transaction (soft check runs earlier).
      final norm = payload['citizenship_no_norm'] as String?;
      if (norm != null && norm.isNotEmpty) {
        final dup = await txn.query(DbConstants.citizen,
            columns: ['id'],
            where: 'citizenship_no_norm = ? AND is_active = 1',
            whereArgs: [norm],
            limit: 1);
        if (dup.isNotEmpty) throw const DuplicateRecordException();
      }
      return _writer.insert(txn, payload,
          syncStatus: 'pending',
          versionNumber: 0,
          createdBy: createdBy,
          wardId: wardId);
    });
  }

  Future<bool> citizenshipNoExists(String citizenshipNoNorm) async {
    final db = await _database.db;
    final rows = await db.query(DbConstants.citizen,
        columns: ['id'],
        where: 'citizenship_no_norm = ? AND is_active = 1',
        whereArgs: [citizenshipNoNorm],
        limit: 1);
    return rows.isNotEmpty;
  }

  Future<bool> nidExists(String nid) async {
    final db = await _database.db;
    final rows = await db.query(DbConstants.citizen,
        columns: ['id'],
        where: 'nid = ? AND is_active = 1',
        whereArgs: [nid],
        limit: 1);
    return rows.isNotEmpty;
  }

  Future<List<LocalCitizenRecord>> recentRecords({int limit = 20}) async {
    final db = await _database.db;
    final rows = await db.query(DbConstants.citizen,
        where: 'is_active = 1', orderBy: 'created_at DESC', limit: limit);
    return rows.map(LocalCitizenRecord.fromRow).toList();
  }

  /// All records, optionally filtered by name / citizenship number and
  /// sync status ('pending' | 'synced' | 'conflict' | 'failed').
  Future<List<LocalCitizenRecord>> searchRecords({
    String query = '',
    String? syncStatus,
  }) async {
    final db = await _database.db;
    final trimmed = query.trim();
    final where = StringBuffer('is_active = 1');
    final args = <Object?>[];
    if (trimmed.isNotEmpty) {
      where.write(' AND (name_en LIKE ? OR name_np LIKE ? '
          'OR citizenship_no_norm LIKE ?)');
      args.addAll(['%$trimmed%', '%$trimmed%', '%$trimmed%']);
    }
    if (syncStatus != null) {
      where.write(' AND sync_status = ?');
      args.add(syncStatus);
    }
    final rows = await db.query(
      DbConstants.citizen,
      where: where.toString(),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'created_at DESC',
    );
    return rows.map(LocalCitizenRecord.fromRow).toList();
  }

  /// Full stored record (citizen + satellites) reassembled into the wire
  /// payload shape, for the record detail screen.
  Future<Map<String, dynamic>?> payloadFor(String localRecordId) async {
    final db = await _database.db;
    final rows = await db.query(DbConstants.citizen,
        where: 'local_record_id = ? OR id = ?',
        whereArgs: [localRecordId, localRecordId],
        limit: 1);
    if (rows.isEmpty) return null;
    final citizen = rows.first.cast<String, dynamic>();
    final id = citizen['id'] as String;

    Future<Map<String, dynamic>?> satellite(String table) async {
      final r = await db.query(table,
          where: 'citizen_id = ?', whereArgs: [id], limit: 1);
      if (r.isEmpty) return null;
      final map = Map<String, dynamic>.from(r.first);
      if (map['sub_fields'] is String) {
        map['sub_fields'] = jsonDecode(map['sub_fields'] as String);
      }
      return map;
    }

    Map<String, dynamic>? household;
    if (citizen['household_id'] != null) {
      final r = await db.query(DbConstants.household,
          where: 'id = ?', whereArgs: [citizen['household_id']], limit: 1);
      if (r.isNotEmpty) household = r.first.cast<String, dynamic>();
    }
    final links = await db.query(DbConstants.familyLink,
        where: 'citizen_id = ?', whereArgs: [id]);

    return {
      ...citizen,
      'photo_path': citizen['photo_url'],
      'employment_profile': await satellite(DbConstants.employmentProfile),
      'education_record': await satellite(DbConstants.educationRecord),
      'disability_profile': await satellite(DbConstants.disabilityProfile),
      'household': household,
      'gis': await satellite(DbConstants.citizenGis),
      'family_links': [for (final l in links) Map<String, dynamic>.from(l)],
    };
  }

  Future<LocalQueueStats> stats() async {
    final db = await _database.db;
    final today = DateTime.now();
    final startOfDay =
        DateTime(today.year, today.month, today.day).toIso8601String();

    Future<int> count(String where, List<Object?> args) async {
      final result = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM ${DbConstants.citizen} WHERE is_active = 1'
        '${where.isEmpty ? '' : ' AND $where'}',
        args,
      );
      return (result.first['c'] as int?) ?? 0;
    }

    return LocalQueueStats(
      registrationsToday: await count('created_at >= ?', [startOfDay]),
      pendingSync:
          await count("sync_status IN ('pending', 'failed')", const []),
      totalRecords: await count('', const []),
      conflicts: await count("sync_status = 'conflict'", const []),
    );
  }
}
