import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:latlong2/latlong.dart';

import '../../../core/constants/enums.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/db_constants.dart';

/// One point of interest on the ward map (seeded reference data).
class WardPoi {
  const WardPoi({
    required this.id,
    required this.wardId,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.nameNp,
    this.description,
  });

  final String id;
  final String wardId;
  final String name;
  final String? nameNp;
  final PoiCategory category;
  final double latitude;
  final double longitude;
  final String? description;

  factory WardPoi.fromRow(Map<String, Object?> row) => WardPoi(
        id: row['id'] as String,
        wardId: row['ward_id'] as String,
        name: row['name'] as String,
        nameNp: row['name_np'] as String?,
        category: PoiCategory.fromValue(row['category'] as String),
        latitude: (row['latitude'] as num).toDouble(),
        longitude: (row['longitude'] as num).toDouble(),
        description: row['description'] as String?,
      );
}

/// A registered citizen's household location (from citizen_gis).
class CitizenPin {
  const CitizenPin({
    required this.citizenId,
    required this.name,
    required this.wardId,
    required this.latitude,
    required this.longitude,
    required this.syncStatus,
  });

  final String citizenId;
  final String name;
  final String? wardId;
  final double latitude;
  final double longitude;
  final String syncStatus;
}

/// Reads map layers straight from the on-device store, so the Map tab works
/// fully offline (no tile server, no API key — by design).
class MapLocalDatasource {
  MapLocalDatasource({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  /// POIs, optionally scoped to one ward (ward admins).
  Future<List<WardPoi>> pois({String? wardId}) async {
    final db = await _database.db;
    final rows = await db.query(
      DbConstants.poi,
      where: wardId != null ? 'ward_id = ?' : null,
      whereArgs: wardId != null ? [wardId] : null,
      orderBy: 'category, name',
    );
    return rows.map(WardPoi.fromRow).toList();
  }

  /// Citizen household pins (only citizens with a captured GPS fix).
  Future<List<CitizenPin>> citizenPins({String? wardId}) async {
    final db = await _database.db;
    final rows = await db.rawQuery('''
      SELECT c.id, c.name_en, c.ward_id, c.sync_status,
             g.latitude, g.longitude
      FROM ${DbConstants.citizenGis} g
      JOIN ${DbConstants.citizen} c ON c.id = g.citizen_id
      WHERE c.is_active = 1
        AND g.latitude IS NOT NULL AND g.longitude IS NOT NULL
        ${wardId != null ? 'AND c.ward_id = ?' : ''}
    ''', wardId != null ? [wardId] : null);
    return [
      for (final row in rows)
        CitizenPin(
          citizenId: row['id'] as String,
          name: (row['name_en'] as String?) ?? '',
          wardId: row['ward_id'] as String?,
          latitude: (row['latitude'] as num).toDouble(),
          longitude: (row['longitude'] as num).toDouble(),
          syncStatus: (row['sync_status'] as String?) ?? 'pending',
        ),
    ];
  }

  /// ward id → ward number, for the LBA's ward filter chips.
  Future<Map<String, int>> wardNumbers() async {
    final db = await _database.db;
    final rows = await db.query(DbConstants.ward, orderBy: 'ward_no');
    return {
      for (final row in rows) row['id'] as String: row['ward_no'] as int,
    };
  }

  Map<String, List<LatLng>>? _boundaryCache;

  /// Every ward's boundary polygon (ward_id → vertex ring) — the full
  /// municipality choropleth, not just the one currently in focus.
  Future<Map<String, List<LatLng>>> allBoundaries() async {
    if (_boundaryCache == null) {
      final raw = jsonDecode(
              await rootBundle.loadString('assets/seed/ward_boundaries.json'))
          as Map<String, dynamic>;
      _boundaryCache = {
        for (final entry in raw.entries)
          if (entry.value is List)
            entry.key: [
              for (final vertex in entry.value as List)
                LatLng((vertex as List)[0] as double, vertex[1] as double),
            ],
      };
    }
    return _boundaryCache!;
  }

  /// Approximate ward boundary polygon (asset reference data), or null when
  /// no shape is recorded for the ward.
  Future<List<LatLng>?> boundary(String wardId) async =>
      (await allBoundaries())[wardId];
}
