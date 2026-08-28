import '../../../core/database/app_database.dart';
import '../../../core/database/db_constants.dart';

/// Resolves ward numbers and municipality names for display — the on-device
/// reference tables seeded alongside citizens (assets/seed/geography.json).
///
/// Exists so every screen that needs to say "this is Ward N of Municipality
/// X" (dashboard header, profile) reads the same seeded source instead of
/// each hard-coding its own placeholder text.
class ReferenceDataService {
  ReferenceDataService({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<int?> wardNumber(String? wardId) async {
    if (wardId == null) return null;
    final db = await _database.db;
    final rows = await db.query(DbConstants.ward,
        columns: ['ward_no'], where: 'id = ?', whereArgs: [wardId], limit: 1);
    return rows.isEmpty ? null : rows.first['ward_no'] as int?;
  }

  Future<String?> municipalityName(String? municipalityId) async {
    if (municipalityId == null) return null;
    final db = await _database.db;
    final rows = await db.query(DbConstants.municipality,
        columns: ['name'],
        where: 'id = ?',
        whereArgs: [municipalityId],
        limit: 1);
    return rows.isEmpty ? null : rows.first['name'] as String?;
  }
}
