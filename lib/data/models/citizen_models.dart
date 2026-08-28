import 'dart:convert';

import '../../core/constants/enums.dart';

/// Lightweight citizen row for lists (jurisdiction-scoped, sync badge).
class CitizenSummary {
  const CitizenSummary({
    required this.id,
    required this.nameEn,
    required this.nameNp,
    required this.citizenshipNo,
    required this.syncStatus,
    this.wardId,
    this.nid,
    this.dob,
    this.photoUrl,
    this.versionNumber = 0,
    this.isActive = true,
  });

  final String id;
  final String nameEn;
  final String nameNp;
  final String citizenshipNo;
  final RecordSyncStatus syncStatus;
  final String? wardId;
  final String? nid;
  final DateTime? dob;
  final String? photoUrl;
  final int versionNumber;
  final bool isActive;

  factory CitizenSummary.fromMap(Map<String, dynamic> map) => CitizenSummary(
        id: map['id'] as String,
        nameEn: (map['name_en'] as String?) ?? '',
        nameNp: (map['name_np'] as String?) ?? '',
        citizenshipNo: (map['citizenship_no'] as String?) ?? '',
        syncStatus: RecordSyncStatus.fromValue(
            (map['sync_status'] as String?) ?? 'pending'),
        wardId: map['ward_id'] as String?,
        nid: map['nid'] as String?,
        dob: map['dob'] == null ? null : DateTime.tryParse(map['dob'] as String),
        photoUrl: map['photo_url'] as String?,
        versionNumber: (map['version_number'] as int?) ?? 0,
        isActive: ((map['is_active'] as int?) ?? 1) == 1,
      );
}

/// Full citizen row + satellites — body of GET /citizens/{id}.
///
/// The citizen map keeps the raw snake_case fields (they are identical in
/// SQLite and in the server JSON) so the detail tabs and the edit form can
/// render any field without a bespoke accessor per column.
class CitizenDetail {
  const CitizenDetail({
    required this.summary,
    required this.citizen,
    this.employment,
    this.disability,
    this.education,
    this.household,
    this.gis,
    this.familyLinks = const [],
  });

  final CitizenSummary summary;
  final Map<String, dynamic> citizen;
  final Map<String, dynamic>? employment;
  final Map<String, dynamic>? disability;
  final Map<String, dynamic>? education;
  final Map<String, dynamic>? household;
  final Map<String, dynamic>? gis;
  final List<FamilyLinkModel> familyLinks;

  factory CitizenDetail.fromMap(Map<String, dynamic> map) {
    final citizen = (map['citizen'] as Map).cast<String, dynamic>();
    return CitizenDetail(
      summary: CitizenSummary.fromMap(citizen),
      citizen: citizen,
      employment: (map['employment'] as Map?)?.cast<String, dynamic>(),
      disability: (map['disability'] as Map?)?.cast<String, dynamic>(),
      education: (map['education'] as Map?)?.cast<String, dynamic>(),
      household: (map['household'] as Map?)?.cast<String, dynamic>(),
      gis: (map['gis'] as Map?)?.cast<String, dynamic>(),
      familyLinks: ((map['family_links'] as List?) ?? const [])
          .map((e) => FamilyLinkModel.fromMap((e as Map).cast<String, dynamic>()))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() => {
        'citizen': citizen,
        'employment': employment,
        'disability': disability,
        'education': education,
        'household': household,
        'gis': gis,
        'family_links': familyLinks.map((e) => e.toMap()).toList(),
      };
}

class FamilyLinkModel {
  const FamilyLinkModel({
    required this.id,
    required this.citizenId,
    required this.relationType,
    this.relatedCitizenId,
    this.relatedNameText,
    this.relatedCitizenshipNo,
    this.linkStatus = FamilyLinkStatus.pending,
  });

  final String id;
  final String citizenId;
  final FamilyRelationType relationType;
  final String? relatedCitizenId;
  final String? relatedNameText;
  final String? relatedCitizenshipNo;
  final FamilyLinkStatus linkStatus;

  factory FamilyLinkModel.fromMap(Map<String, dynamic> map) => FamilyLinkModel(
        id: map['id'] as String,
        citizenId: map['citizen_id'] as String,
        relationType:
            FamilyRelationType.fromValue(map['relation_type'] as String),
        relatedCitizenId: map['related_citizen_id'] as String?,
        relatedNameText: map['related_name_text'] as String?,
        relatedCitizenshipNo: map['related_citizenship_no'] as String?,
        linkStatus: FamilyLinkStatus.fromValue(
            (map['link_status'] as String?) ?? 'pending'),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'citizen_id': citizenId,
        'relation_type': relationType.value,
        'related_citizen_id': relatedCitizenId,
        'related_name_text': relatedNameText,
        'related_citizenship_no': relatedCitizenshipNo,
        'link_status': linkStatus.value,
      };
}

/// Decodes a JSON TEXT column that may be null/empty.
Map<String, dynamic>? decodeJsonColumn(Object? raw) {
  if (raw == null) return null;
  final s = raw as String;
  if (s.isEmpty) return null;
  return (jsonDecode(s) as Map).cast<String, dynamic>();
}
