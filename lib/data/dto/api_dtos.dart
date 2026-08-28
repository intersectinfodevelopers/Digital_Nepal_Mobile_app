/// Request/response DTOs matching the (future) Spring API bodies.
///
/// Field names are the server's snake_case JSON keys — identity fields are
/// PLAINTEXT (`nid`, `dob`, `phone`, …); the server encrypts on its side.
library;

import '../../core/constants/enums.dart';

/// Generic page wrapper for GET list endpoints.
class PageResult<T> {
  const PageResult({
    required this.items,
    this.page = 0,
    this.totalItems = 0,
  });

  final List<T> items;
  final int page;
  final int totalItems;
}

/// GET /citizens query parameters.
class CitizenQuery {
  const CitizenQuery({
    this.search = '',
    this.syncStatus,
    this.wardId,
    this.page = 0,
    this.pageSize = 50,
  });

  /// Matches name_np / name_en / citizenship number.
  final String search;
  final RecordSyncStatus? syncStatus;
  final String? wardId;
  final int page;
  final int pageSize;
}

class GrievanceQuery {
  const GrievanceQuery({this.status, this.wardId, this.page = 0});

  final GrievanceStatus? status;
  final String? wardId;
  final int page;
}

/// POST /citizens body (architecture §8.4.1): flat citizen fields + nested
/// employment / disability / household / education / family_links / gps.
///
/// The map is produced by `RegistrationPayloadMapper` — its keys are already
/// the exact wire keys, so this wrapper only adds type intent at the seam.
class CitizenCreateRequest {
  const CitizenCreateRequest(this.json);

  final Map<String, dynamic> json;

  Map<String, dynamic> toJson() => json;
}

/// PUT /citizens/{id} body — creates an edit_approval, never a direct write.
class EditRequest {
  const EditRequest({required this.newValues, required this.reason});

  final Map<String, dynamic> newValues;
  final String reason;

  Map<String, dynamic> toJson() => {'new_values': newValues, 'reason': reason};
}

/// POST /citizens/{id}/family body. Must carry either [relatedCitizenId] or
/// [relatedNameText] (§14 family_link rule; validated by the caller).
class FamilyLinkRequest {
  const FamilyLinkRequest({
    required this.relationType,
    this.relatedCitizenId,
    this.relatedNameText,
    this.relatedCitizenshipNo,
  });

  final FamilyRelationType relationType;
  final String? relatedCitizenId;
  final String? relatedNameText;
  final String? relatedCitizenshipNo;

  Map<String, dynamic> toJson() => {
        'relation_type': relationType.value,
        'related_citizen_id': relatedCitizenId,
        'related_name_text': relatedNameText,
        'related_citizenship_no': relatedCitizenshipNo,
      };
}

/// POST /id-cards/initiate body.
class IdCardInitiateRequest {
  const IdCardInitiateRequest({
    required this.citizenId,
    required this.cardType,
  });

  final String citizenId;
  final IdCardType cardType;

  Map<String, dynamic> toJson() =>
      {'citizen_id': citizenId, 'card_type': cardType.value};
}

/// POST /grievances body.
class GrievanceRequest {
  const GrievanceRequest({
    required this.citizenId,
    required this.category,
    required this.description,
    this.attachmentUrls = const [],
  });

  final String? citizenId;
  final GrievanceCategory category;
  final String description;
  final List<String> attachmentUrls;

  Map<String, dynamic> toJson() => {
        'citizen_id': citizenId,
        'category': category.value,
        'description': description,
        'attachment_urls': attachmentUrls,
      };
}

/// POST /benefits/disburse body.
class DisbursementRequest {
  const DisbursementRequest({
    required this.citizenId,
    required this.benefitType,
    required this.amountNpr,
    required this.method,
    this.period,
    this.proofPhotoUrl,
  });

  final String citizenId;
  final BenefitType benefitType;
  final double amountNpr;
  final DisbursementMethod method;
  final String? period;
  final String? proofPhotoUrl;

  Map<String, dynamic> toJson() => {
        'citizen_id': citizenId,
        'benefit_type': benefitType.value,
        'amount_npr': amountNpr,
        'method': method.value,
        'period': period,
        'proof_photo_url': proofPhotoUrl,
      };
}

// ---- offline sync ------------------------------------------------------------

/// One record inside POST /sync/submit.
class SyncRecord {
  const SyncRecord({
    required this.localRecordId,
    required this.versionNumber,
    required this.data,
  });

  final String localRecordId;

  /// 0 = new (never synced); otherwise the last server version the device saw.
  final int versionNumber;
  final Map<String, dynamic> data;

  Map<String, dynamic> toJson() => {
        'local_record_id': localRecordId,
        'version_number': versionNumber,
        'data': data,
      };
}

/// POST /sync/submit body. [batchId] is the deterministic client UUID —
/// generated once, persisted, reused verbatim on every retry (idempotency).
class SyncBatchRequest {
  const SyncBatchRequest({
    required this.batchId,
    required this.deviceId,
    required this.submittedBy,
    required this.records,
  });

  final String batchId;
  final String deviceId;
  final String submittedBy;
  final List<SyncRecord> records;

  Map<String, dynamic> toJson() => {
        'batch_id': batchId,
        'device_id': deviceId,
        'submitted_by': submittedBy,
        'records': records.map((r) => r.toJson()).toList(),
      };
}

class SyncSubmitResponse {
  const SyncSubmitResponse({
    required this.batchId,
    required this.alreadyProcessed,
  });

  final String batchId;

  /// True when the server had already processed this batch UUID — the retry
  /// is treated as success without re-processing (idempotent submit).
  final bool alreadyProcessed;
}

/// Per-record outcome inside GET /sync/batch/{id}/status.
class SyncRecordResult {
  const SyncRecordResult({
    required this.localRecordId,
    required this.accepted,
    this.serverId,
    this.newVersionNumber,
    this.conflictId,
  });

  final String localRecordId;
  final bool accepted;
  final String? serverId;
  final int? newVersionNumber;

  /// Set when a version mismatch produced a sync_conflict_registry row.
  final String? conflictId;

  bool get isConflict => conflictId != null;
}

/// GET /sync/batch/{id}/status body.
class SyncBatchStatusDto {
  const SyncBatchStatusDto({
    required this.batchId,
    required this.status,
    this.results = const [],
    this.errorMessage,
  });

  final String batchId;
  final SyncBatchStatus status;
  final List<SyncRecordResult> results;
  final String? errorMessage;
}

/// POST /sync/conflicts/{id}/resolve body.
class ConflictResolutionRequest {
  const ConflictResolutionRequest({
    required this.resolution,
    this.mergedValues,
  });

  /// RESOLVED_SERVER | RESOLVED_DEVICE | RESOLVED_MERGE
  final ConflictResolution resolution;

  /// Field-level picks when [resolution] is RESOLVED_MERGE.
  final Map<String, dynamic>? mergedValues;

  Map<String, dynamic> toJson() => {
        'resolution': resolution.value,
        'merged_values': mergedValues,
      };
}
