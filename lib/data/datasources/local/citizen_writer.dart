import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/db_constants.dart';

/// Writes a `CitizenCreateRequest` payload (the wire JSON produced by
/// `RegistrationPayloadMapper`) into the local schema — citizen row plus all
/// captured satellites — inside the caller's transaction.
///
/// Shared by the offline save path (sync_status `pending`) and by the mock
/// server's direct-create path (sync_status `synced`), so the two can never
/// drift apart on field mapping.
class CitizenWriter {
  const CitizenWriter();

  Future<String> insert(
    DatabaseExecutor txn,
    Map<String, dynamic> payload, {
    required String syncStatus,
    required int versionNumber,
    String? createdBy,
    String? wardId,
  }) async {
    final id = (payload['id'] as String?) ?? 'cit-${const Uuid().v4()}';
    final now = DateTime.now().toIso8601String();

    String? householdId;
    final household = (payload['household'] as Map?)?.cast<String, dynamic>();
    if (household != null && household.values.any((v) => v != null)) {
      householdId = 'hh-$id';
      await txn.insert(DbConstants.household, {
        'id': householdId,
        'ward_id': wardId,
        'house_type': household['house_type'],
        'construction_type': household['construction_type'],
        'room_count': household['room_count'],
        'land_owned': household['land_owned'] == true ? 1 : 0,
        'land_area_ropani': household['land_area_ropani'],
        'electricity': household['electricity'],
        'water_source': household['water_source'],
        'sanitation': household['sanitation'],
        'internet_access': household['internet_access'],
        'has_bank_account': household['has_bank_account'] == true ? 1 : 0,
        'bank_name': household['bank_name'],
        'monthly_income_band': household['monthly_income_band'],
        'dependent_count': household['dependent_count'],
        'created_at': now,
        'updated_at': now,
      });
    }

    await txn.insert(DbConstants.citizen, {
      'id': id,
      'ward_id': wardId,
      'household_id': householdId,
      'created_by': createdBy,
      'nid': payload['nid'],
      'citizenship_no': payload['citizenship_no'],
      'citizenship_no_norm': payload['citizenship_no_norm'],
      'passport_no': payload['passport_no'],
      'name_np': payload['name_np'],
      'name_en': payload['name_en'],
      'dob': payload['dob'],
      'sex': payload['sex'],
      'blood_group': payload['blood_group'],
      'phone': payload['phone'],
      'phone_alt': payload['phone_alt'],
      'email': payload['email'],
      'tole': payload['tole'],
      'religion': payload['religion'],
      'ethnicity': payload['ethnicity'],
      'mother_tongue': payload['mother_tongue'],
      'digital_literacy': payload['digital_literacy'],
      'has_smartphone': payload['has_smartphone'] == true ? 1 : 0,
      'photo_url': payload['photo_path'],
      'consent_recorded_at': payload['consent_recorded_at'],
      'consent_channel': payload['consent_channel'],
      'sync_status': syncStatus,
      'version_number': versionNumber,
      'local_record_id': payload['local_record_id'] ?? const Uuid().v4(),
      'device_id': payload['device_id'],
      'last_synced_at': syncStatus == 'synced' ? now : null,
      'registration_channel': payload['registration_channel'],
      'is_active': 1,
      'created_at': now,
      'updated_at': now,
    });

    final employment =
        (payload['employment_profile'] as Map?)?.cast<String, dynamic>();
    if (employment != null && employment['category'] != null) {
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

    final education =
        (payload['education_record'] as Map?)?.cast<String, dynamic>();
    if (education != null && education['level'] != null) {
      await txn.insert(DbConstants.educationRecord, {
        'id': 'edu-$id',
        'citizen_id': id,
        'level': education['level'],
        'status': education['status'],
        'institution': education['institution'],
        'institution_type': education['institution_type'],
        'study_location': education['study_location'],
        'abroad_country': education['abroad_country'],
        'study_location_ward_id': education['study_location_ward_id'],
        'created_at': now,
      });
    }

    final disability =
        (payload['disability_profile'] as Map?)?.cast<String, dynamic>();
    if (disability != null) {
      await txn.insert(DbConstants.disabilityProfile, {
        'id': 'dis-$id',
        'citizen_id': id,
        'disability_type': disability['disability_type'],
        'severity_body': disability['severity_body'] ?? 0,
        'severity_activity': disability['severity_activity'] ?? 0,
        'severity_participation': disability['severity_participation'] ?? 0,
        'affected_area_other': disability['affected_area_other'],
        'certificate_issued': disability['certificate_issued'] == true ? 1 : 0,
        'created_at': now,
      });
    }

    final gis = (payload['gis'] as Map?)?.cast<String, dynamic>();
    if (gis != null) {
      await txn.insert(DbConstants.citizenGis, {
        'id': 'gis-$id',
        'citizen_id': id,
        'latitude': gis['latitude'],
        'longitude': gis['longitude'],
        'accuracy_m': gis['location_accuracy_m'] ?? gis['accuracy_m'],
        'risk_zone': gis['risk_zone'],
        'road_type_to_highway': gis['road_type_to_highway'],
        'created_at': now,
      });
    }

    for (final raw in (payload['family_links'] as List?) ?? const []) {
      final link = (raw as Map).cast<String, dynamic>();
      // Auto-link by citizenship number when the relative is registered.
      String? relatedId = link['related_citizen_id'] as String?;
      if (relatedId == null) {
        final relatedNo = (link['related_citizenship_no'] as String?) ?? '';
        final norm =
            relatedNo.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
        if (norm.isNotEmpty) {
          final match = await txn.query(DbConstants.citizen,
              columns: ['id'],
              where: 'citizenship_no_norm = ? AND is_active = 1',
              whereArgs: [norm],
              limit: 1);
          if (match.isNotEmpty) relatedId = match.first['id'] as String;
        }
      }
      await txn.insert(DbConstants.familyLink, {
        'id': const Uuid().v4(),
        'citizen_id': id,
        'relation_type': link['relation_type'],
        'related_citizen_id': relatedId,
        'related_name_text': link['related_name_text'],
        'related_citizenship_no': link['related_citizenship_no'],
        'link_status': relatedId != null ? 'linked' : 'pending',
        'created_at': now,
      });
    }

    return id;
  }
}
