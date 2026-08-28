import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/db_constants.dart';
import '../remote/mock/eligibility_service.dart';

/// Loads the `assets/seed/*.json` bundle into SQLite on first run (or when
/// [AppConstants.seedVersion] is bumped) so the mock API has a realistic
/// Kathmandu pilot dataset: geography, users per role, ~25 citizens with
/// satellites and GPS fixes, ward POIs (hospitals/temples/…), eligibility
/// rules/results, ID cards, grievances, and two seeded conflicts.
class SeedLoader {
  SeedLoader({AppDatabase? database, EligibilityService? eligibility})
      : _database = database ?? AppDatabase.instance,
        _eligibility = eligibility ?? const EligibilityService();

  final AppDatabase _database;
  final EligibilityService _eligibility;

  bool _checked = false;

  Future<void> ensureSeeded() async {
    if (_checked) return;
    final version = await _database.readMeta(DbConstants.metaSeedVersion);
    if (version != '${AppConstants.seedVersion}') {
      await _load();
      await _database.writeMeta(
          DbConstants.metaSeedVersion, '${AppConstants.seedVersion}');
    }
    _checked = true;
  }

  Future<void> _load() async {
    final db = await _database.db;

    final geography = jsonDecode(
            await rootBundle.loadString('assets/seed/geography.json'))
        as Map<String, dynamic>;
    final users =
        jsonDecode(await rootBundle.loadString('assets/seed/users.json'))
            as List;
    final citizens =
        jsonDecode(await rootBundle.loadString('assets/seed/citizens.json'))
            as List;
    final rules = jsonDecode(
            await rootBundle.loadString('assets/seed/eligibility_rules.json'))
        as List;
    final idCards =
        jsonDecode(await rootBundle.loadString('assets/seed/id_cards.json'))
            as List;
    final grievances =
        jsonDecode(await rootBundle.loadString('assets/seed/grievances.json'))
            as List;
    final pois =
        jsonDecode(await rootBundle.loadString('assets/seed/pois.json'))
            as List;

    await db.transaction((txn) async {
      // Re-seeding replaces the demo dataset wholesale.
      for (final table in [
        DbConstants.municipality,
        DbConstants.ward,
        DbConstants.users,
        DbConstants.citizen,
        DbConstants.citizenGis,
        DbConstants.employmentProfile,
        DbConstants.disabilityProfile,
        DbConstants.familyLink,
        DbConstants.educationRecord,
        DbConstants.household,
        DbConstants.idCard,
        DbConstants.grievance,
        DbConstants.eligibilityRule,
        DbConstants.eligibilityResult,
        DbConstants.syncConflictRegistry,
        DbConstants.poi,
      ]) {
        await txn.delete(table);
      }

      final municipality =
          (geography['municipality'] as Map).cast<String, dynamic>();
      await txn.insert(DbConstants.municipality, {
        'id': municipality['id'],
        'name': municipality['name'],
        'type': municipality['type'],
        'province': municipality['province'],
      });
      for (final raw in geography['wards'] as List) {
        final ward = (raw as Map).cast<String, dynamic>();
        await txn.insert(DbConstants.ward, ward);
      }
      for (final raw in users) {
        final user = (raw as Map).cast<String, dynamic>();
        await txn.insert(DbConstants.users, user);
      }
      for (final raw in rules) {
        final rule = (raw as Map).cast<String, dynamic>();
        await txn.insert(DbConstants.eligibilityRule, {
          'id': rule['id'],
          'benefit_type': rule['benefit_type'],
          'name': rule['name'],
          'condition': jsonEncode(rule['condition']),
        });
      }

      for (final raw in citizens) {
        await _insertCitizen(txn, (raw as Map).cast<String, dynamic>());
      }
      for (final raw in idCards) {
        final card = (raw as Map).cast<String, dynamic>();
        await txn.insert(DbConstants.idCard, {
          'updated_at': card['initiated_at'],
          ...card,
        });
      }
      for (final raw in grievances) {
        final grievance = (raw as Map).cast<String, dynamic>();
        await txn.insert(DbConstants.grievance, {
          'updated_at': grievance['filed_at'],
          ...grievance,
        });
      }
      for (final raw in pois) {
        await txn.insert(DbConstants.poi, (raw as Map).cast<String, dynamic>());
      }
    });

    await _seedConflicts(db);
    for (final raw in citizens) {
      await _eligibility.recomputeFor(db, (raw as Map)['id'] as String);
    }
  }

  Future<void> _insertCitizen(
      DatabaseExecutor txn, Map<String, dynamic> seed) async {
    final id = seed['id'] as String;
    final now = DateTime.now().toIso8601String();

    String? householdId;
    final household = (seed['household'] as Map?)?.cast<String, dynamic>();
    if (household != null) {
      householdId = 'hh-$id';
      await txn.insert(DbConstants.household, {
        'id': householdId,
        'ward_id': seed['ward_id'],
        'house_type': household['house_type'],
        'construction_type': household['construction_type'],
        'room_count': household['room_count'],
        'land_owned': household['land_owned'] == true ? 1 : 0,
        'electricity': household['electricity'],
        'water_source': household['water_source'],
        'sanitation': household['sanitation'],
        'internet_access': household['internet_access'],
        'has_bank_account': household['has_bank_account'] == true ? 1 : 0,
        'monthly_income_band': household['monthly_income_band'],
        'dependent_count': household['dependent_count'],
        'created_at': now,
        'updated_at': now,
      });
    }

    await txn.insert(DbConstants.citizen, {
      'id': id,
      'ward_id': seed['ward_id'],
      'household_id': householdId,
      'created_by': seed['created_by'],
      'nid': seed['nid'],
      'citizenship_no': seed['citizenship_no'],
      'citizenship_no_norm': (seed['citizenship_no'] as String)
          .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
          .toUpperCase(),
      'name_np': seed['name_np'],
      'name_en': seed['name_en'],
      'dob': seed['dob'],
      'sex': seed['sex'],
      'blood_group': seed['blood_group'],
      'phone': seed['phone'],
      'email': seed['email'],
      'tole': seed['tole'],
      'religion': seed['religion'],
      'ethnicity': seed['ethnicity'],
      'mother_tongue': seed['mother_tongue'],
      'digital_literacy': seed['digital_literacy'],
      'has_smartphone': seed['has_smartphone'] == true ? 1 : 0,
      'nid_verified': seed['nid_verified'] == true ? 1 : 0,
      'consent_recorded_at': seed['consent_recorded_at'],
      'consent_channel': seed['consent_channel'],
      'sync_status': seed['sync_status'],
      'version_number': seed['version_number'],
      'local_record_id': const Uuid().v4(),
      'registration_channel': seed['registration_channel'],
      'is_active': 1,
      'created_at': now,
      'updated_at': now,
    });

    final employment = (seed['employment'] as Map?)?.cast<String, dynamic>();
    if (employment != null) {
      await txn.insert(DbConstants.employmentProfile, {
        'id': 'emp-$id',
        'citizen_id': id,
        'category': employment['category'],
        'income_band': employment['income_band'],
        'sub_fields': jsonEncode(employment['sub_fields'] ?? const {}),
        'created_at': now,
        'updated_at': now,
      });
    }
    final education = (seed['education'] as Map?)?.cast<String, dynamic>();
    if (education != null) {
      await txn.insert(DbConstants.educationRecord, {
        'id': 'edu-$id',
        'citizen_id': id,
        'level': education['level'],
        'institution': education['institution'],
        'institution_type': education['institution_type'],
        'study_location_ward_id': education['study_location_ward_id'],
        'created_at': now,
      });
    }
    final disability = (seed['disability'] as Map?)?.cast<String, dynamic>();
    if (disability != null) {
      await txn.insert(DbConstants.disabilityProfile, {
        'id': 'dis-$id',
        'citizen_id': id,
        'disability_type': disability['disability_type'],
        'severity_body': disability['severity_body'],
        'severity_activity': disability['severity_activity'],
        'severity_participation': disability['severity_participation'],
        'certificate_issued': disability['certificate_issued'] == true ? 1 : 0,
        'created_at': now,
      });
    }
    final gis = (seed['gis'] as Map?)?.cast<String, dynamic>();
    if (gis != null) {
      await txn.insert(DbConstants.citizenGis, {
        'id': 'gis-$id',
        'citizen_id': id,
        'latitude': gis['latitude'],
        'longitude': gis['longitude'],
        'accuracy_m': gis['accuracy_m'],
        'risk_zone': gis['risk_zone'],
        'road_type_to_highway': gis['road_type_to_highway'],
        'created_at': now,
      });
    }
    for (final raw in (seed['family_links'] as List?) ?? const []) {
      final link = (raw as Map).cast<String, dynamic>();
      await txn.insert(DbConstants.familyLink, {
        'id': const Uuid().v4(),
        'citizen_id': id,
        'relation_type': link['relation_type'],
        'related_citizen_id': link['related_citizen_id'],
        'related_name_text': link['related_name_text'],
        'related_citizenship_no': link['related_citizenship_no'],
        'link_status':
            link['related_citizen_id'] != null ? 'linked' : 'pending',
        'created_at': now,
      });
    }
  }

  /// Seeded citizens with sync_status = 'conflict' get a matching
  /// PENDING_REVIEW registry row (fabricated server copy differing on phone +
  /// tole) so the Local Body screen has real material on first launch.
  Future<void> _seedConflicts(Database db) async {
    final conflicted = await db.query(DbConstants.citizen,
        where: "sync_status = 'conflict'");
    final now = DateTime.now().toIso8601String();
    for (final row in conflicted) {
      final device = Map<String, dynamic>.from(row);
      final server = Map<String, dynamic>.from(device);
      server['phone'] = '9800000000';
      server['tole'] = '${device['tole']} (updated at ward office)';
      server['version_number'] = (device['version_number'] as int) + 1;
      await db.insert(DbConstants.syncConflictRegistry, {
        'id': 'conf-${row['id']}',
        'citizen_id': row['id'],
        'local_record_id': row['local_record_id'],
        'server_version': jsonEncode(server),
        'device_version': jsonEncode(device),
        'conflicting_fields': jsonEncode(['phone', 'tole']),
        'resolution': 'PENDING_REVIEW',
        'created_at': now,
      });
    }
  }
}
