import '../../domain/entities/registration_draft.dart';

/// Serializes a [RegistrationDraft] into the wire payload for
/// POST /citizens and the offline sync batch (CitizenCreateRequest, §8.4.1).
///
/// Field names and enum strings match the server DDL exactly (§8 catalog) so
/// the Spring Batch processor can map records without a translation layer.
/// Identity fields stay PLAINTEXT — encryption is server-side only. Voluntary
/// modules (GPS, disability) are omitted when not captured (doc §10.2).
class RegistrationPayloadMapper {
  const RegistrationPayloadMapper();

  Map<String, dynamic> toPayload(
    RegistrationDraft draft, {
    required String localRecordId,
    required String deviceId,
    required bool online,
  }) {
    final identity = draft.identity;
    return {
      // Sync-state fields (doc §9.1). version_number 0 = new, never synced.
      'local_record_id': localRecordId,
      'device_id': deviceId,
      'version_number': 0,
      'registration_channel': online ? 'ONLINE_MOBILE' : 'OFFLINE_MOBILE',

      // Consent
      'consent_recorded_at': draft.consent.recordedAt?.toIso8601String(),
      'consent_channel': draft.consent.channel?.wireName,

      // Core identity — plaintext by design (server encrypts)
      'name_en': identity.nameEn,
      'name_np': identity.nameNp,
      'citizenship_no': identity.citizenshipNo,
      'citizenship_no_norm': identity.citizenshipNoNorm,
      if (identity.nid.isNotEmpty) 'nid': identity.nid,
      if (identity.passportNo.isNotEmpty) 'passport_no': identity.passportNo,
      'dob': identity.dob?.toIso8601String(),
      'sex': identity.sex?.wireName,
      if (identity.bloodGroup.isNotEmpty) 'blood_group': identity.bloodGroup,
      if (identity.phone.isNotEmpty) 'phone': identity.phone,
      if (identity.phoneAlt.isNotEmpty) 'phone_alt': identity.phoneAlt,
      if (identity.email.isNotEmpty) 'email': identity.email,
      if (identity.tole.isNotEmpty) 'tole': identity.tole,
      if (identity.religion.isNotEmpty) 'religion': identity.religion,
      if (identity.ethnicity.isNotEmpty) 'ethnicity': identity.ethnicity,
      if (identity.motherTongue.isNotEmpty)
        'mother_tongue': identity.motherTongue,
      'digital_literacy': identity.digitalLiteracy?.wireName,
      'has_smartphone': identity.hasSmartphone,
      if (draft.photoPath != null) 'photo_path': draft.photoPath,

      // Family tree — basic links (MVP)
      'family_links': [
        if (draft.family.fatherName.isNotEmpty ||
            draft.family.fatherCitizenshipNo.isNotEmpty)
          {
            'relation_type': 'FATHER',
            'related_name_text': draft.family.fatherName,
            'related_citizenship_no': draft.family.fatherCitizenshipNo,
          },
        if (draft.family.motherName.isNotEmpty ||
            draft.family.motherCitizenshipNo.isNotEmpty)
          {
            'relation_type': 'MOTHER',
            'related_name_text': draft.family.motherName,
            'related_citizenship_no': draft.family.motherCitizenshipNo,
          },
        if (draft.family.spouseName.isNotEmpty ||
            draft.family.spouseCitizenshipNo.isNotEmpty)
          {
            'relation_type': 'SPOUSE',
            'related_name_text': draft.family.spouseName,
            'related_citizenship_no': draft.family.spouseCitizenshipNo,
          },
      ],

      // Employment profile
      'employment_profile': {
        'category': draft.employment.category?.wireName,
        'income_band': draft.employment.incomeBand?.wireName,
        'sub_fields': draft.employment.subFields,
      },

      // Education record — education_location_check fields (§14)
      'education_record': {
        'level': draft.educationLevel?.wireName,
        'status': draft.educationStatus?.name,
        'institution': draft.institution,
        'study_location': draft.studyLocation,
        if (draft.studyAbroad && draft.abroadCountry.isNotEmpty)
          'abroad_country': draft.abroadCountry,
        if (!draft.studyAbroad && draft.studyLocationWard.isNotEmpty)
          'study_location_ward_id': draft.studyLocationWard,
      },

      // Disability profile (WHO ICF) — only when applicable
      if (draft.hasDisability)
        'disability_profile': {
          'disability_type': draft.disabilityType?.wireName,
          'severity_body': draft.affectedAreas.contains(AffectedArea.bodyFunction)
              ? draft.severityLevel
              : 0,
          'severity_activity':
              draft.affectedAreas.contains(AffectedArea.activityLimitation)
                  ? draft.severityLevel
                  : 0,
          'severity_participation': draft.affectedAreas
                  .contains(AffectedArea.participationRestriction)
              ? draft.severityLevel
              : 0,
          if (draft.affectedAreaOther.isNotEmpty)
            'affected_area_other': draft.affectedAreaOther,
          'certificate_issued': draft.certificateIssued ?? false,
        },

      // Household — core fields (poverty_class is server-computed)
      'household': {
        'house_type': draft.household.houseType?.wireName,
        'construction_type': draft.household.constructionType?.value,
        'room_count': draft.household.roomCount,
        'land_owned': draft.household.landOwned,
        if (draft.household.landAreaRopani.isNotEmpty)
          'land_area_ropani': draft.household.landAreaRopani,
        'electricity': draft.household.electricity?.wireName,
        'water_source': draft.household.waterSource?.wireName,
        'sanitation': draft.household.sanitation?.wireName,
        'internet_access': draft.household.internetAccess?.wireName,
        'has_bank_account': draft.household.hasBankAccount,
        if (draft.household.bankName.isNotEmpty)
          'bank_name': draft.household.bankName,
        'monthly_income_band': draft.household.monthlyIncomeBand?.wireName,
        'dependent_count': draft.household.dependentCount,
      },

      // GIS — voluntary
      if (draft.hasLocation)
        'gis': {
          'latitude': draft.latitude,
          'longitude': draft.longitude,
          'location_accuracy_m': draft.accuracyMeters?.round(),
        },
    };
  }
}
