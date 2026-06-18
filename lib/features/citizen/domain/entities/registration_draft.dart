import '../../../../core/constants/enums.dart';

/// Primary disability category (Disability Information step).
enum DisabilityType {
  physical,
  visual,
  hearing,
  speech,
  intellectual,
  psychosocial,
  multiple,
  other,
}

extension DisabilityTypeX on DisabilityType {
  String get label => switch (this) {
        DisabilityType.physical => 'Physical',
        DisabilityType.visual => 'Visual',
        DisabilityType.hearing => 'Hearing',
        DisabilityType.speech => 'Speech',
        DisabilityType.intellectual => 'Intellectual',
        DisabilityType.psychosocial => 'Psychosocial',
        DisabilityType.multiple => 'Multiple',
        DisabilityType.other => 'Other',
      };
}

/// Where the disability has its effect (multi-select).
enum AffectedArea { bodyFunction, activityLimitation, participationRestriction }

extension AffectedAreaX on AffectedArea {
  String get label => switch (this) {
        AffectedArea.bodyFunction => 'Body Function',
        AffectedArea.activityLimitation => 'Activity Limitation',
        AffectedArea.participationRestriction => 'Participation Restriction',
      };
}

/// Highest education level (Education Details step).
enum EducationLevel {
  none,
  primary,
  lowerSecondary,
  secondary,
  higherSecondary,
  bachelor,
  master,
  doctorate,
}

extension EducationLevelX on EducationLevel {
  String get label => switch (this) {
        EducationLevel.none => 'No formal education',
        EducationLevel.primary => 'Primary (1-5)',
        EducationLevel.lowerSecondary => 'Lower Secondary (6-8)',
        EducationLevel.secondary => 'Secondary (9-10)',
        EducationLevel.higherSecondary => 'Higher Secondary (11-12)',
        EducationLevel.bachelor => "Bachelor's",
        EducationLevel.master => "Master's",
        EducationLevel.doctorate => 'Doctorate',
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
    this.disabilityType,
    this.severityLevel = 0,
    this.affectedAreas = const {},
    this.certificateIssued,
    this.photoCaptured = false,
    this.photoPath,
    this.educationLevel,
    this.educationStatus,
    this.institution = '',
    this.studyLocation = '',
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.syncStatus = SyncStatus.idle,
  });

  // Disability Information
  final DisabilityType? disabilityType;
  final int severityLevel;
  final Set<AffectedArea> affectedAreas;
  final bool? certificateIssued;

  // Citizen Photograph
  final bool photoCaptured;
  final String? photoPath;

  // Education Details
  final EducationLevel? educationLevel;
  final EducationStatus? educationStatus;
  final String institution;
  final String studyLocation;

  // GPS & Map
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;

  // Offline bookkeeping
  final SyncStatus syncStatus;

  bool get hasLocation => latitude != null && longitude != null;

  RegistrationDraft copyWith({
    DisabilityType? disabilityType,
    int? severityLevel,
    Set<AffectedArea>? affectedAreas,
    bool? certificateIssued,
    bool? photoCaptured,
    String? photoPath,
    EducationLevel? educationLevel,
    EducationStatus? educationStatus,
    String? institution,
    String? studyLocation,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    SyncStatus? syncStatus,
  }) {
    return RegistrationDraft(
      disabilityType: disabilityType ?? this.disabilityType,
      severityLevel: severityLevel ?? this.severityLevel,
      affectedAreas: affectedAreas ?? this.affectedAreas,
      certificateIssued: certificateIssued ?? this.certificateIssued,
      photoCaptured: photoCaptured ?? this.photoCaptured,
      photoPath: photoPath ?? this.photoPath,
      educationLevel: educationLevel ?? this.educationLevel,
      educationStatus: educationStatus ?? this.educationStatus,
      institution: institution ?? this.institution,
      studyLocation: studyLocation ?? this.studyLocation,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
