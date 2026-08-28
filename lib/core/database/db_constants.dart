class DbConstants {
  DbConstants._();

  static const String databaseName = 'platform_mobile.db';
  static const int schemaVersion = 3;

  /// v1 legacy queue table (payload JSON blobs). Kept so an upgrade never
  /// loses field data; v2 writes go to [citizen] + satellite tables.
  static const String citizenRecords = 'citizen_records';

  // --- v2 device schema (build brief §6) -----------------------------------
  static const String citizen = 'citizen';
  static const String citizenGis = 'citizen_gis';
  static const String employmentProfile = 'employment_profile';
  static const String disabilityProfile = 'disability_profile';
  static const String familyLink = 'family_link';
  static const String educationRecord = 'education_record';
  static const String household = 'household';
  static const String idCard = 'id_card';
  static const String grievance = 'grievance';
  static const String editApproval = 'edit_approval';
  static const String eligibilityResult = 'eligibility_result';
  static const String benefitDisbursement = 'benefit_disbursement';
  static const String syncBatch = 'sync_batch';
  static const String syncConflictRegistry = 'sync_conflict_registry';
  static const String users = 'users';
  static const String municipality = 'municipality';
  static const String ward = 'ward';
  static const String eligibilityRule = 'eligibility_rule';
  static const String poi = 'poi';

  /// Single-row key/value store: device_id, active batch UUID, last_synced_at.
  static const String meta = 'meta';

  // meta keys
  static const String metaDeviceId = 'device_id';
  static const String metaActiveBatchId = 'active_batch_id';
  static const String metaLastSyncedAt = 'last_synced_at';
  static const String metaSeedVersion = 'seed_version';
}
