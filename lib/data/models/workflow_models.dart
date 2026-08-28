import 'dart:convert';

import '../../core/constants/enums.dart';

/// edit_approval row — an edit is a *proposal*, never a direct mutation.
class EditApprovalModel {
  const EditApprovalModel({
    required this.id,
    required this.citizenId,
    required this.submittedBy,
    required this.status,
    this.oldValues = const {},
    this.newValues = const {},
    this.reason,
    this.reviewedBy,
    this.reviewReason,
    this.createdAt,
    this.reviewedAt,
    this.citizenName,
  });

  final String id;
  final String citizenId;
  final String submittedBy;
  final EditApprovalStatus status;
  final Map<String, dynamic> oldValues;
  final Map<String, dynamic> newValues;
  final String? reason;
  final String? reviewedBy;
  final String? reviewReason;
  final DateTime? createdAt;
  final DateTime? reviewedAt;

  /// Denormalised for the queue list UI (joined in by the data source).
  final String? citizenName;

  factory EditApprovalModel.fromMap(Map<String, dynamic> map) =>
      EditApprovalModel(
        id: map['id'] as String,
        citizenId: map['citizen_id'] as String,
        submittedBy: map['submitted_by'] as String,
        status: EditApprovalStatus.fromValue(map['status'] as String),
        oldValues: _json(map['old_values']),
        newValues: _json(map['new_values']),
        reason: map['reason'] as String?,
        reviewedBy: map['reviewed_by'] as String?,
        reviewReason: map['review_reason'] as String?,
        createdAt: _date(map['created_at']),
        reviewedAt: _date(map['reviewed_at']),
        citizenName: map['citizen_name'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'citizen_id': citizenId,
        'submitted_by': submittedBy,
        'status': status.value,
        'old_values': jsonEncode(oldValues),
        'new_values': jsonEncode(newValues),
        'reason': reason,
        'reviewed_by': reviewedBy,
        'review_reason': reviewReason,
        'created_at': createdAt?.toIso8601String(),
        'reviewed_at': reviewedAt?.toIso8601String(),
      };
}

/// sync_conflict_registry row — server vs device snapshots for review.
class SyncConflictModel {
  const SyncConflictModel({
    required this.id,
    required this.resolution,
    this.batchId,
    this.citizenId,
    this.localRecordId,
    this.serverVersion = const {},
    this.deviceVersion = const {},
    this.conflictingFields = const [],
    this.resolvedBy,
    this.createdAt,
    this.resolvedAt,
    this.citizenName,
  });

  final String id;
  final ConflictResolution resolution;
  final String? batchId;
  final String? citizenId;
  final String? localRecordId;
  final Map<String, dynamic> serverVersion;
  final Map<String, dynamic> deviceVersion;
  final List<String> conflictingFields;
  final String? resolvedBy;
  final DateTime? createdAt;
  final DateTime? resolvedAt;
  final String? citizenName;

  factory SyncConflictModel.fromMap(Map<String, dynamic> map) =>
      SyncConflictModel(
        id: map['id'] as String,
        resolution: ConflictResolution.fromValue(
            (map['resolution'] as String?) ?? 'PENDING_REVIEW'),
        batchId: map['batch_id'] as String?,
        citizenId: map['citizen_id'] as String?,
        localRecordId: map['local_record_id'] as String?,
        serverVersion: _json(map['server_version']),
        deviceVersion: _json(map['device_version']),
        conflictingFields: _jsonList(map['conflicting_fields']),
        resolvedBy: map['resolved_by'] as String?,
        createdAt: _date(map['created_at']),
        resolvedAt: _date(map['resolved_at']),
        citizenName: map['citizen_name'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'resolution': resolution.value,
        'batch_id': batchId,
        'citizen_id': citizenId,
        'local_record_id': localRecordId,
        'server_version': jsonEncode(serverVersion),
        'device_version': jsonEncode(deviceVersion),
        'conflicting_fields': jsonEncode(conflictingFields),
        'resolved_by': resolvedBy,
        'created_at': createdAt?.toIso8601String(),
        'resolved_at': resolvedAt?.toIso8601String(),
      };
}

class IdCardModel {
  const IdCardModel({
    required this.id,
    required this.citizenId,
    required this.cardType,
    required this.status,
    this.pdfUrl,
    this.qrHash,
    this.reason,
    this.initiatedBy,
    this.initiatedAt,
    this.updatedAt,
    this.expiresAt,
    this.citizenName,
  });

  final String id;
  final String citizenId;
  final IdCardType cardType;
  final IdCardStatus status;
  final String? pdfUrl;
  final String? qrHash;
  final String? reason;
  final String? initiatedBy;
  final DateTime? initiatedAt;
  final DateTime? updatedAt;
  final DateTime? expiresAt;
  final String? citizenName;

  factory IdCardModel.fromMap(Map<String, dynamic> map) => IdCardModel(
        id: map['id'] as String,
        citizenId: map['citizen_id'] as String,
        cardType: IdCardType.fromValue(map['card_type'] as String),
        status: IdCardStatus.fromValue(map['status'] as String),
        pdfUrl: map['pdf_url'] as String?,
        qrHash: map['qr_hash'] as String?,
        reason: map['reason'] as String?,
        initiatedBy: map['initiated_by'] as String?,
        initiatedAt: _date(map['initiated_at']),
        updatedAt: _date(map['updated_at']),
        expiresAt: _date(map['expires_at']),
        citizenName: map['citizen_name'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'citizen_id': citizenId,
        'card_type': cardType.value,
        'status': status.value,
        'pdf_url': pdfUrl,
        'qr_hash': qrHash,
        'reason': reason,
        'initiated_by': initiatedBy,
        'initiated_at': initiatedAt?.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
        'expires_at': expiresAt?.toIso8601String(),
      };
}

class GrievanceModel {
  const GrievanceModel({
    required this.id,
    required this.category,
    required this.status,
    this.citizenId,
    this.trackingCode,
    this.description,
    this.attachmentUrls = const [],
    this.filedBy,
    this.filedAt,
    this.updatedAt,
    this.closedAt,
    this.citizenName,
  });

  final String id;
  final GrievanceCategory category;
  final GrievanceStatus status;
  final String? citizenId;
  final String? trackingCode;
  final String? description;
  final List<String> attachmentUrls;
  final String? filedBy;
  final DateTime? filedAt;
  final DateTime? updatedAt;
  final DateTime? closedAt;
  final String? citizenName;

  /// Reopen allowed within 30 days of closure (§10.6).
  bool get canReopen =>
      status.isClosed &&
      closedAt != null &&
      DateTime.now().difference(closedAt!).inDays <= 30;

  factory GrievanceModel.fromMap(Map<String, dynamic> map) => GrievanceModel(
        id: map['id'] as String,
        category: GrievanceCategory.fromValue(map['category'] as String),
        status: GrievanceStatus.fromValue(map['status'] as String),
        citizenId: map['citizen_id'] as String?,
        trackingCode: map['tracking_code'] as String?,
        description: map['description'] as String?,
        attachmentUrls: _jsonList(map['attachment_urls']),
        filedBy: map['filed_by'] as String?,
        filedAt: _date(map['filed_at']),
        updatedAt: _date(map['updated_at']),
        closedAt: _date(map['closed_at']),
        citizenName: map['citizen_name'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'category': category.value,
        'status': status.value,
        'citizen_id': citizenId,
        'tracking_code': trackingCode,
        'description': description,
        'attachment_urls': jsonEncode(attachmentUrls),
        'filed_by': filedBy,
        'filed_at': filedAt?.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
        'closed_at': closedAt?.toIso8601String(),
      };
}

class EligibilityResultModel {
  const EligibilityResultModel({
    required this.id,
    required this.citizenId,
    required this.benefitType,
    required this.eligible,
    this.evidence = const {},
    this.computedAt,
  });

  final String id;
  final String citizenId;
  final BenefitType benefitType;
  final bool eligible;
  final Map<String, dynamic> evidence;
  final DateTime? computedAt;

  factory EligibilityResultModel.fromMap(Map<String, dynamic> map) =>
      EligibilityResultModel(
        id: map['id'] as String,
        citizenId: map['citizen_id'] as String,
        benefitType: BenefitType.fromValue(map['benefit_type'] as String),
        eligible: ((map['eligible'] as int?) ?? 0) == 1,
        evidence: _json(map['evidence']),
        computedAt: _date(map['computed_at']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'citizen_id': citizenId,
        'benefit_type': benefitType.value,
        'eligible': eligible ? 1 : 0,
        'evidence': jsonEncode(evidence),
        'computed_at': computedAt?.toIso8601String(),
      };
}

class BenefitDisbursementModel {
  const BenefitDisbursementModel({
    required this.id,
    required this.citizenId,
    required this.benefitType,
    required this.amountNpr,
    required this.method,
    this.period,
    this.proofPhotoUrl,
    this.disbursedBy,
    this.disbursedAt,
  });

  final String id;
  final String citizenId;
  final BenefitType benefitType;
  final double amountNpr;
  final DisbursementMethod method;
  final String? period;
  final String? proofPhotoUrl;
  final String? disbursedBy;
  final DateTime? disbursedAt;

  factory BenefitDisbursementModel.fromMap(Map<String, dynamic> map) =>
      BenefitDisbursementModel(
        id: map['id'] as String,
        citizenId: map['citizen_id'] as String,
        benefitType: BenefitType.fromValue(map['benefit_type'] as String),
        amountNpr: (map['amount_npr'] as num).toDouble(),
        method: DisbursementMethod.fromValue(map['method'] as String),
        period: map['period'] as String?,
        proofPhotoUrl: map['proof_photo_url'] as String?,
        disbursedBy: map['disbursed_by'] as String?,
        disbursedAt: _date(map['disbursed_at']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'citizen_id': citizenId,
        'benefit_type': benefitType.value,
        'amount_npr': amountNpr,
        'method': method.value,
        'period': period,
        'proof_photo_url': proofPhotoUrl,
        'disbursed_by': disbursedBy,
        'disbursed_at': disbursedAt?.toIso8601String(),
      };
}

// ---- shared decoding helpers -------------------------------------------------

Map<String, dynamic> _json(Object? raw) {
  if (raw == null) return const {};
  if (raw is Map) return raw.cast<String, dynamic>();
  final s = raw as String;
  if (s.isEmpty) return const {};
  return (jsonDecode(s) as Map).cast<String, dynamic>();
}

List<String> _jsonList(Object? raw) {
  if (raw == null) return const [];
  if (raw is List) return raw.cast<String>();
  final s = raw as String;
  if (s.isEmpty) return const [];
  return (jsonDecode(s) as List).cast<String>();
}

DateTime? _date(Object? raw) =>
    raw == null ? null : DateTime.tryParse(raw as String);
