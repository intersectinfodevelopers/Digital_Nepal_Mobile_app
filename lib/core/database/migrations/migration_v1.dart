import 'package:sqflite/sqflite.dart';

import '../db_constants.dart';

/// Initial on-device schema.
///
/// Columns mirror the server sync contract (doc §9.1): local_record_id is the
/// client UUID generated before server assignment, version_number starts at 1,
/// sync_status ∈ pending/synced/conflict/failed. citizenship_no_norm is the
/// sanitized citizenship number used for local duplicate prevention (unique).
Future<void> migrationV1(Database db) async {
  await db.execute('''
    CREATE TABLE ${DbConstants.citizenRecords} (
      local_record_id     TEXT PRIMARY KEY,
      server_record_id    TEXT,
      payload_json        TEXT NOT NULL,
      name_en             TEXT NOT NULL,
      citizenship_no_norm TEXT NOT NULL UNIQUE,
      sync_status         TEXT NOT NULL DEFAULT 'pending',
      version_number      INTEGER NOT NULL DEFAULT 1,
      retry_count         INTEGER NOT NULL DEFAULT 0,
      last_error          TEXT,
      created_at          TEXT NOT NULL,
      updated_at          TEXT NOT NULL,
      last_synced_at      TEXT
    )
  ''');
  await db.execute(
    'CREATE INDEX idx_records_status ON ${DbConstants.citizenRecords}(sync_status)',
  );
  await db.execute('''
    CREATE TABLE ${DbConstants.meta} (
      key   TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
  ''');
}
