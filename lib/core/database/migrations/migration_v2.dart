import 'package:sqflite/sqflite.dart';

import '../db_constants.dart';

/// v2 — full device subset of the server schema (build brief §6).
///
/// Identity fields are PLAINTEXT on the device by design: AES/HMAC is a
/// server-side (Spring service layer) responsibility; the app never encrypts.
/// Enums are stored as their exact CHECK-constraint string values; timestamps
/// as ISO-8601 TEXT; jsonb columns as JSON-encoded TEXT.
Future<void> migrationV2(Database db) async {
  // ---- reference data ------------------------------------------------------
  await db.execute('''
    CREATE TABLE ${DbConstants.municipality} (
      id       TEXT PRIMARY KEY,
      name     TEXT NOT NULL,
      type     TEXT NOT NULL,            -- RURAL_MUNICIPALITY | ...
      province TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.ward} (
      id              TEXT PRIMARY KEY,
      municipality_id TEXT NOT NULL,
      ward_no         INTEGER NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.users} (
      id                TEXT PRIMARY KEY,
      username          TEXT NOT NULL UNIQUE,
      password          TEXT,             -- mock auth only; real auth is JWT
      full_name         TEXT NOT NULL,
      role              TEXT NOT NULL,    -- WARD_ADMIN | LOCAL_BODY_ADMIN | ...
      jurisdiction_type TEXT NOT NULL,    -- WARD | MUNICIPALITY | ...
      ward_id           TEXT,
      municipality_id   TEXT,
      failed_attempts   INTEGER NOT NULL DEFAULT 0,
      is_active         INTEGER NOT NULL DEFAULT 1
    )
  ''');

  // ---- citizen + satellites ------------------------------------------------
  await db.execute('''
    CREATE TABLE ${DbConstants.citizen} (
      id                   TEXT PRIMARY KEY,
      ward_id              TEXT,
      household_id         TEXT,
      created_by           TEXT,
      nid                  TEXT,
      citizenship_no       TEXT,
      citizenship_no_norm  TEXT,
      passport_no          TEXT,
      name_np              TEXT,
      name_en              TEXT,
      dob                  TEXT,
      sex                  TEXT,
      blood_group          TEXT,
      phone                TEXT,
      phone_alt            TEXT,
      email                TEXT,
      tole                 TEXT,
      religion             TEXT,
      ethnicity            TEXT,
      mother_tongue        TEXT,
      digital_literacy     TEXT,
      has_smartphone       INTEGER,
      photo_url            TEXT,
      nid_verified         INTEGER NOT NULL DEFAULT 0,
      consent_recorded_at  TEXT,
      consent_channel      TEXT,
      consent_withdrawn_at TEXT,
      sync_status          TEXT NOT NULL DEFAULT 'pending',
      version_number       INTEGER NOT NULL DEFAULT 0,
      local_record_id      TEXT,
      device_id            TEXT,
      last_synced_at       TEXT,
      registration_channel TEXT,
      is_active            INTEGER NOT NULL DEFAULT 1,
      created_at           TEXT,
      updated_at           TEXT,
      pending_batch_id     TEXT,
      retry_count          INTEGER NOT NULL DEFAULT 0,  -- local-only bookkeeping
      last_error           TEXT                          -- local-only bookkeeping
    )
  ''');
  await db.execute(
      'CREATE INDEX idx_citizen_sync_status ON ${DbConstants.citizen}(sync_status)');
  await db.execute(
      'CREATE INDEX idx_citizen_ward ON ${DbConstants.citizen}(ward_id)');
  await db
      .execute('CREATE INDEX idx_citizen_nid ON ${DbConstants.citizen}(nid)');
  await db.execute(
      'CREATE INDEX idx_citizen_cno ON ${DbConstants.citizen}(citizenship_no_norm)');

  await db.execute('''
    CREATE TABLE ${DbConstants.citizenGis} (
      id                   TEXT PRIMARY KEY,
      citizen_id           TEXT NOT NULL,
      latitude             REAL,
      longitude            REAL,
      accuracy_m           INTEGER,
      risk_zone            TEXT,
      road_type_to_highway TEXT,
      distance_to_road_km  REAL,
      created_at           TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.employmentProfile} (
      id         TEXT PRIMARY KEY,
      citizen_id TEXT NOT NULL,
      category   TEXT,
      income_band TEXT,
      sub_fields TEXT,                    -- JSON
      created_at TEXT,
      updated_at TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.disabilityProfile} (
      id                     TEXT PRIMARY KEY,
      citizen_id             TEXT NOT NULL,
      disability_type        TEXT,
      severity_body          INTEGER NOT NULL DEFAULT 0,
      severity_activity      INTEGER NOT NULL DEFAULT 0,
      severity_participation INTEGER NOT NULL DEFAULT 0,
      affected_area_other    TEXT,
      certificate_issued     INTEGER NOT NULL DEFAULT 0,
      certificate_no         TEXT,
      created_at             TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.familyLink} (
      id                     TEXT PRIMARY KEY,
      citizen_id             TEXT NOT NULL,
      relation_type          TEXT NOT NULL, -- FATHER | MOTHER | SPOUSE | CHILD
      related_citizen_id     TEXT,
      related_name_text      TEXT,
      related_citizenship_no TEXT,
      link_status            TEXT NOT NULL DEFAULT 'pending',
      created_at             TEXT
    )
  ''');
  await db.execute(
      'CREATE INDEX idx_family_citizen ON ${DbConstants.familyLink}(citizen_id)');
  await db.execute('''
    CREATE TABLE ${DbConstants.educationRecord} (
      id                     TEXT PRIMARY KEY,
      citizen_id             TEXT NOT NULL,
      level                  TEXT,
      status                 TEXT,
      institution            TEXT,
      institution_type       TEXT,
      study_location         TEXT,
      abroad_country         TEXT,
      study_location_ward_id TEXT,
      scholarship_type       TEXT,
      dropout_risk_score     INTEGER,
      created_at             TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.household} (
      id                  TEXT PRIMARY KEY,
      ward_id             TEXT,
      house_type          TEXT,
      construction_type   TEXT,
      room_count          INTEGER,
      land_owned          INTEGER NOT NULL DEFAULT 0,
      land_area_ropani    TEXT,
      electricity         TEXT,
      water_source        TEXT,
      sanitation          TEXT,
      internet_access     TEXT,
      has_bank_account    INTEGER NOT NULL DEFAULT 0,
      bank_name           TEXT,
      monthly_income_band TEXT,
      dependent_count     INTEGER,
      poverty_class       TEXT,           -- computed server-side; cached here
      created_at          TEXT,
      updated_at          TEXT
    )
  ''');

  // ---- workflows -----------------------------------------------------------
  await db.execute('''
    CREATE TABLE ${DbConstants.idCard} (
      id           TEXT PRIMARY KEY,
      citizen_id   TEXT NOT NULL,
      card_type    TEXT NOT NULL,
      status       TEXT NOT NULL DEFAULT 'INITIATED',
      pdf_url      TEXT,
      qr_hash      TEXT,
      reason       TEXT,                  -- rejection / revocation reason
      initiated_by TEXT,
      initiated_at TEXT,
      updated_at   TEXT,
      expires_at   TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.grievance} (
      id              TEXT PRIMARY KEY,
      citizen_id      TEXT,
      tracking_code   TEXT UNIQUE,
      category        TEXT NOT NULL,
      description     TEXT,
      status          TEXT NOT NULL DEFAULT 'RECEIVED',
      attachment_urls TEXT,               -- JSON array
      filed_by        TEXT,
      filed_at        TEXT,
      updated_at      TEXT,
      closed_at       TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.editApproval} (
      id            TEXT PRIMARY KEY,
      citizen_id    TEXT NOT NULL,
      submitted_by  TEXT NOT NULL,
      old_values    TEXT,                 -- JSON snapshot of changed fields
      new_values    TEXT,                 -- JSON proposed values
      reason        TEXT,
      status        TEXT NOT NULL DEFAULT 'PENDING_APPROVAL',
      reviewed_by   TEXT,
      review_reason TEXT,
      created_at    TEXT,
      reviewed_at   TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.eligibilityResult} (
      id           TEXT PRIMARY KEY,
      citizen_id   TEXT NOT NULL,
      benefit_type TEXT NOT NULL,
      eligible     INTEGER NOT NULL,
      evidence     TEXT,                  -- JSON
      computed_at  TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.eligibilityRule} (
      id           TEXT PRIMARY KEY,
      benefit_type TEXT NOT NULL,
      name         TEXT,
      condition    TEXT NOT NULL          -- JSON condition expression
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.benefitDisbursement} (
      id              TEXT PRIMARY KEY,
      citizen_id      TEXT NOT NULL,
      benefit_type    TEXT NOT NULL,
      amount_npr      REAL NOT NULL,
      method          TEXT NOT NULL,      -- CASH | BANK_TRANSFER | ...
      period          TEXT,
      proof_photo_url TEXT,
      disbursed_by    TEXT,
      disbursed_at    TEXT
    )
  ''');

  // ---- sync ----------------------------------------------------------------
  await db.execute('''
    CREATE TABLE ${DbConstants.syncBatch} (
      id             TEXT PRIMARY KEY,    -- deterministic client UUID
      ward_id        TEXT,
      submitted_by   TEXT,
      device_id      TEXT,
      record_count   INTEGER NOT NULL DEFAULT 0,
      conflict_count INTEGER NOT NULL DEFAULT 0,
      status         TEXT NOT NULL DEFAULT 'PROCESSING',
      submitted_at   TEXT,
      completed_at   TEXT,
      error_message  TEXT,
      results        TEXT               -- JSON per-record outcomes (mock server)
    )
  ''');
  await db.execute('''
    CREATE TABLE ${DbConstants.syncConflictRegistry} (
      id                 TEXT PRIMARY KEY,
      batch_id           TEXT,
      citizen_id         TEXT,
      local_record_id    TEXT,
      server_version     TEXT,            -- JSON
      device_version     TEXT,            -- JSON
      conflicting_fields TEXT,            -- JSON array of field names
      resolution         TEXT NOT NULL DEFAULT 'PENDING_REVIEW',
      resolved_by        TEXT,
      created_at         TEXT,
      resolved_at        TEXT
    )
  ''');
}
