import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'db_constants.dart';
import 'migrations/migration_v1.dart';
import 'migrations/migration_v2.dart';
import 'migrations/migration_v3.dart';

/// sqflite-backed on-device store (doc §4.2: "records are written to a local
/// SQLite database with sync_status=pending").
///
/// Singleton; opens lazily on first use. Feature datasources talk to [db]
/// directly; the meta helpers cover the cross-cutting sync bookkeeping
/// (device id, active batch UUID, last sync time).
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  /// Ordered migration list — index 0 creates schema v1, index 1 upgrades to
  /// v2, … A fresh install runs them all; an upgrade runs only the missing
  /// tail, so field data is never wiped by a schema change.
  static final List<Future<void> Function(Database)> _migrations = [
    migrationV1,
    migrationV2,
    migrationV3,
  ];

  Future<Database> _open() async {
    final path = '${await getDatabasesPath()}/${DbConstants.databaseName}';
    return openDatabase(
      path,
      version: DbConstants.schemaVersion,
      onCreate: (db, version) async {
        for (var v = 0; v < version; v++) {
          await _migrations[v](db);
        }
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        for (var v = oldVersion; v < newVersion; v++) {
          await _migrations[v](db);
        }
      },
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  // --- meta helpers -------------------------------------------------------

  Future<String?> readMeta(String key) async {
    final rows = await (await db).query(
      DbConstants.meta,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> writeMeta(String key, String value) async {
    await (await db).insert(
      DbConstants.meta,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteMeta(String key) async {
    await (await db)
        .delete(DbConstants.meta, where: 'key = ?', whereArgs: [key]);
  }

  /// Stable per-install device identifier (doc: device_id on every record).
  Future<String> deviceId() async {
    var id = await readMeta(DbConstants.metaDeviceId);
    if (id == null) {
      id = const Uuid().v4();
      await writeMeta(DbConstants.metaDeviceId, id);
    }
    return id;
  }
}
