import '../../../../core/constants/enums.dart';
import 'census_modules.dart';

export 'census_modules.dart';

/// Primary disability category (Disability Information step) — §8 catalog.
enum DisabilityType {
  physical,
  sensoryVision,
  sensoryHearing,
  intellectual,
  psychosocial,
  speech,
  multiple,
}

extension DisabilityTypeX on DisabilityType {
  String get label => switch (this) {
        DisabilityType.physical => 'Physical',
        DisabilityType.sensoryVision => 'Sensory — vision',
        DisabilityType.sensoryHearing => 'Sensory — hearing',
        DisabilityType.intellectual => 'Intellectual',
        DisabilityType.psychosocial => 'Psychosocial',
        DisabilityType.speech => 'Speech',
        DisabilityType.multiple => 'Multiple',
      };

  String get wireName => switch (this) {
        DisabilityType.physical => 'PHYSICAL',
        DisabilityType.sensoryVision => 'SENSORY_VISION',
        DisabilityType.sensoryHearing => 'SENSORY_HEARING',
        DisabilityType.intellectual => 'INTELLECTUAL',
        DisabilityType.psychosocial => 'PSYCHOSOCIAL',
        DisabilityType.speech => 'SPEECH',
        DisabilityType.multiple => 'MULTIPLE',
      };
}

/// Where the disability has its effect (multi-select).
enum AffectedArea {
  bodyFunction,
  activityLimitation,
  participationRestriction,
  other,
}

extension AffectedAreaX on AffectedArea {
  String get label => switch (this) {
        AffectedArea.bodyFunction => 'Body Function',
        AffectedArea.activityLimitation => 'Activity Limitation',
        AffectedArea.participationRestriction => 'Participation Restriction',
        AffectedArea.other => 'Other',
      };
}

/// Highest education level (Education Details step) — §8 catalog.
enum EducationLevel {
  noFormal,
  basic1to5,
  basic6to8,
  secondary9to10,
  higherSecondary11to12,
  bachelor,
  master,
  phd,
  technicalCertificate,
}

extension EducationLevelX on EducationLevel {
  String get label => switch (this) {
        EducationLevel.noFormal => 'No formal education',
        EducationLevel.basic1to5 => 'Basic (1-5)',
        EducationLevel.basic6to8 => 'Basic (6-8)',
        EducationLevel.secondary9to10 => 'Secondary (9-10)',
        EducationLevel.higherSecondary11to12 => 'Higher Secondary (11-12)',
        EducationLevel.bachelor => "Bachelor's",
        EducationLevel.master => "Master's",
        EducationLevel.phd => 'PhD',
        EducationLevel.technicalCertificate => 'Technical certificate',
      };

  String get wireName => switch (this) {
        EducationLevel.noFormal => 'NO_FORMAL',
        EducationLevel.basic1to5 => 'BASIC_1_5',
        EducationLevel.basic6to8 => 'BASIC_6_8',
        EducationLevel.secondary9to10 => 'SECONDARY_9_10',
        EducationLevel.higherSecondary11to12 => 'HIGHER_SECONDARY_11_12',
        EducationLevel.bachelor => 'BACHELOR',
        EducationLevel.master => 'MASTER',
        EducationLevel.phd => 'PHD',
        EducationLevel.technicalCertificate => 'TECHNICAL_CERTIFICATE',
      };
}

/// Current enrolment status.
enum EducationStatus { currentlyStudying, completed, droppedOut, notApplicable }

extension EducationStatusX on EducationStatus {
  String get label => switch (this) {
        EducationStatus.currentlyStudying => 'Currently studying',
        EducationStatus.completed => 'Completed',
        EducationStatus.droppedOut => 'Dropped out',
        EducationStatus.notApplicable => 'Not applicable',
      };
}

/// In-progress citizen registration captured in the field.
///
/// This is the single source of truth the wizard fills step by step. It is kept
/// deliberately plain (immutable + [copyWith]) so it can be serialised into the
/// local offline store and later mapped to an API payload by the data layer —
/// the same draft serves the offline build now and the online sync later. Every
/// field is nullable/empty-tolerant because a draft can be saved half-complete.
class RegistrationDraft {
  const RegistrationDraft({
    this.consent = const ConsentInfo(),
    this.identity = const CoreIdentity(),
    this.family = const FamilyInfo(),
    this.employment = const EmploymentInfo(),
    this.household = const HouseholdInfo(),
    this.hasDisability = false,
    this.disabilityType,
    this.severityLevel = 0,
    this.affectedAreas = const {},
    this.affectedAreaOther = '',
    this.certificateIssued,
    this.photoCaptured = false,
    this.photoPath,
    this.educationLevel,
    this.educationStatus,
    this.institution = '',
    this.studyLocation = '',
    this.studyAbroad = false,
    this.abroadCountry = '',
    this.studyLocationWard = '',
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.syncStatus = SyncStatus.idle,
  });

  // Census modules (doc Part 3)
  final ConsentInfo consent;
  final CoreIdentity identity;
  final FamilyInfo family;
  final EmploymentInfo employment;
  final HouseholdInfo household;

  // Disability Information — only serialized when [hasDisability] is true.
  final bool hasDisability;
  final DisabilityType? disabilityType;
  final int severityLevel;
  final Set<AffectedArea> affectedAreas;

  /// Free-text detail captured when [AffectedArea.other] is selected.
  final String affectedAreaOther;
  final bool? certificateIssued;

  // Citizen Photograph
  final bool photoCaptured;
  final String? photoPath;

  // Education Details
  final EducationLevel? educationLevel;
  final EducationStatus? educationStatus;
  final String institution;
  final String studyLocation;

  /// education_location_check (§14): NO_FORMAL, or abroad ⇒ [abroadCountry]
  /// required, otherwise [studyLocationWard] required.
  final bool studyAbroad;
  final String abroadCountry;
  final String studyLocationWard;

  // GPS & Map
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;

  // Offline bookkeeping
  final SyncStatus syncStatus;

  bool get hasLocation => latitude != null && longitude != null;

  RegistrationDraft copyWith({
    ConsentInfo? consent,
    CoreIdentity? identity,
    FamilyInfo? family,
    EmploymentInfo? employment,
    HouseholdInfo? household,
    bool? hasDisability,
    DisabilityType? disabilityType,
    int? severityLevel,
    Set<AffectedArea>? affectedAreas,
    String? affectedAreaOther,
    bool? certificateIssued,
    bool? photoCaptured,
    String? photoPath,
    EducationLevel? educationLevel,
    EducationStatus? educationStatus,
    String? institution,
    String? studyLocation,
    bool? studyAbroad,
    String? abroadCountry,
    String? studyLocationWard,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    SyncStatus? syncStatus,
  }) {
    return RegistrationDraft(
      consent: consent ?? this.consent,
      identity: identity ?? this.identity,
      family: family ?? this.family,
      employment: employment ?? this.employment,
      household: household ?? this.household,
      hasDisability: hasDisability ?? this.hasDisability,
      disabilityType: disabilityType ?? this.disabilityType,
      severityLevel: severityLevel ?? this.severityLevel,
      affectedAreas: affectedAreas ?? this.affectedAreas,
      affectedAreaOther: affectedAreaOther ?? this.affectedAreaOther,
      certificateIssued: certificateIssued ?? this.certificateIssued,
      photoCaptured: photoCaptured ?? this.photoCaptured,
      photoPath: photoPath ?? this.photoPath,
      educationLevel: educationLevel ?? this.educationLevel,
      educationStatus: educationStatus ?? this.educationStatus,
      institution: institution ?? this.institution,
      studyLocation: studyLocation ?? this.studyLocation,
      studyAbroad: studyAbroad ?? this.studyAbroad,
      abroadCountry: abroadCountry ?? this.abroadCountry,
      studyLocationWard: studyLocationWard ?? this.studyLocationWard,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
