import 'package:sqflite/sqflite.dart';

import '../db_constants.dart';

/// v3 — ward points of interest for the Map tab.
///
/// POIs (hospitals, temples, schools, government buildings, heritage sites)
/// are reference data seeded from `assets/seed/pois.json`; the real system
/// would sync them from the municipality GIS layer.
Future<void> migrationV3(Database db) async {
  await db.execute('''
    CREATE TABLE ${DbConstants.poi} (
      id          TEXT PRIMARY KEY,
      ward_id     TEXT NOT NULL,
      name        TEXT NOT NULL,
      name_np     TEXT,
      category    TEXT NOT NULL,          -- HOSPITAL | TEMPLE | SCHOOL | ...
      latitude    REAL NOT NULL,
      longitude   REAL NOT NULL,
      description TEXT
    )
  ''');
  await db
      .execute('CREATE INDEX idx_poi_ward ON ${DbConstants.poi}(ward_id)');
}
