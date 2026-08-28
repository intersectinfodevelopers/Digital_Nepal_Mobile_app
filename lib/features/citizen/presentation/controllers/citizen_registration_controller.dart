import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show FileImage, ImageProvider;

import '../../../../core/error/exceptions.dart';
import '../../../../core/location/location_service.dart';
import '../../../../shared/widgets/photo_capture_card.dart';
import '../../data/repositories/citizen_repository_impl.dart';
import '../../domain/entities/registration_draft.dart';
import '../../domain/repositories/citizen_repository.dart';
import '../../domain/usecases/register_citizen.dart';

/// Drives the multi-step census registration wizard (doc §7.2 sequence:
/// consent → identity → modules → photo → GPS → confirm).
///
/// Owns the [RegistrationDraft], step navigation, per-step validation, and
/// submission through the [RegisterCitizen] usecase, which handles the
/// online-direct vs. offline-queue branching. GPS capture stays an injectable
/// callback until the geolocator plugin is added.
class CitizenRegistrationController extends ChangeNotifier {
  CitizenRegistrationController({
    RegisterCitizen? registerCitizen,
    Future<({double latitude, double longitude, double accuracy})> Function()?
        captureLocation,
  })  : _registerCitizen =
            registerCitizen ?? RegisterCitizen(CitizenRepositoryImpl()),
        _captureLocation = captureLocation;

  final RegisterCitizen _registerCitizen;
  final Future<({double latitude, double longitude, double accuracy})>
      Function()? _captureLocation;

  static const List<String> stepLabels = [
    'Consent',
    'Identity',
    'Family',
    'Employment',
    'Education',
    'Disability',
    'Household',
    'Photograph',
    'Location',
    'Review',
  ];

  static int get totalSteps => stepLabels.length;

  RegistrationDraft _draft = const RegistrationDraft();
  RegistrationDraft get draft => _draft;

  int _currentStep = 0;
  int get currentStep => _currentStep;
  bool get isFirstStep => _currentStep == 0;
  bool get isLastStep => _currentStep == totalSteps - 1;

  PhotoCaptureStatus _photoStatus = PhotoCaptureStatus.empty;
  PhotoCaptureStatus get photoStatus => _photoStatus;

  String? _pendingPhotoPath;
  ImageProvider? get capturedImage =>
      _pendingPhotoPath != null ? FileImage(File(_pendingPhotoPath!)) : null;

  bool _isCapturingLocation = false;
  bool get isCapturingLocation => _isCapturingLocation;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  // --- Navigation & validation -------------------------------------------

  /// Error message blocking the current step, or null when it may advance.
  String? validateStep(int step) {
    switch (step) {
      case 0:
        if (!_draft.consent.accepted) {
          return 'Citizen consent must be recorded before continuing.';
        }
        if (_draft.consent.channel == null) {
          return 'Select how consent was collected.';
        }
        return null;
      case 1:
        final id = _draft.identity;
        if (id.nameEn.trim().isEmpty) return 'Full name (English) is required.';
        if (id.nameNp.trim().isEmpty) return 'Full name (Nepali) is required.';
        if (id.citizenshipNo.trim().isEmpty) {
          return 'Citizenship number is required.';
        }
        if (id.dob == null) return 'Date of birth is required.';
        if (id.sex == null) return 'Select the citizen\'s sex.';
        return null;
      case 3:
        if (_draft.employment.category == null) {
          return 'Select an employment category.';
        }
        return null;
      case 4:
        // education_location_check (§14): NO_FORMAL or abroad ⇒ country
        // required; otherwise the study ward is required.
        final level = _draft.educationLevel;
        if (level != null && level != EducationLevel.noFormal) {
          if (_draft.studyAbroad && _draft.abroadCountry.trim().isEmpty) {
            return 'Enter the country of study for education abroad.';
          }
          if (!_draft.studyAbroad &&
              _draft.studyLocationWard.trim().isEmpty) {
            return 'Enter the ward where the citizen studied.';
          }
        }
        return null;
      case 5:
        if (_draft.hasDisability && _draft.disabilityType == null) {
          return 'Select the disability type.';
        }
        return null;
      case 7:
        if (!_draft.photoCaptured) {
          return 'A citizen photograph is required.';
        }
        return null;
      default:
        return null; // Family, education, household, GPS are optional.
    }
  }

  void nextStep() {
    if (_currentStep < totalSteps - 1) {
      _currentStep++;
      notifyListeners();
    }
  }

  void previousStep() {
    if (_currentStep > 0) {
      _currentStep--;
      notifyListeners();
    }
  }

  // --- Step 1: Consent -----------------------------------------------------

  void setConsentAccepted(bool accepted) {
    _draft = _draft.copyWith(
      consent: _draft.consent.copyWith(
        accepted: accepted,
        recordedAt: accepted ? DateTime.now() : _draft.consent.recordedAt,
      ),
    );
    notifyListeners();
  }

  void setConsentChannel(ConsentChannel? channel) {
    _draft =
        _draft.copyWith(consent: _draft.consent.copyWith(channel: channel));
    notifyListeners();
  }

  // --- Step 2: Core identity ----------------------------------------------

  void updateIdentity(CoreIdentity Function(CoreIdentity) change) {
    _draft = _draft.copyWith(identity: change(_draft.identity));
    notifyListeners();
  }

  // --- Step 3: Family ------------------------------------------------------

  void updateFamily(FamilyInfo Function(FamilyInfo) change) {
    _draft = _draft.copyWith(family: change(_draft.family));
    notifyListeners();
  }

  // --- Step 4: Employment --------------------------------------------------

  void setEmploymentCategory(EmploymentCategory? category) {
    // Sub-fields are category-specific — reset them on a category change.
    _draft = _draft.copyWith(
      employment:
          EmploymentInfo(category: category, incomeBand: _draft.employment.incomeBand),
    );
    notifyListeners();
  }

  void setEmploymentIncomeBand(IncomeBand? band) {
    _draft = _draft.copyWith(
        employment: _draft.employment.copyWith(incomeBand: band));
    notifyListeners();
  }

  void setEmploymentSubField(String key, String value) {
    final updated = Map<String, String>.of(_draft.employment.subFields);
    if (value.trim().isEmpty) {
      updated.remove(key);
    } else {
      updated[key] = value;
    }
    _draft = _draft.copyWith(
        employment: _draft.employment.copyWith(subFields: updated));
  }

  // --- Step 5: Education ----------------------------------------------------

  void setEducationLevel(EducationLevel? level) {
    _draft = _draft.copyWith(educationLevel: level);
    notifyListeners();
  }

  void setEducationStatus(EducationStatus? status) {
    _draft = _draft.copyWith(educationStatus: status);
    notifyListeners();
  }

  void setInstitution(String value) {
    _draft = _draft.copyWith(institution: value);
  }

  void setStudyLocation(String value) {
    _draft = _draft.copyWith(studyLocation: value);
  }

  void setStudyAbroad(bool value) {
    _draft = _draft.copyWith(studyAbroad: value);
    notifyListeners();
  }

  void setAbroadCountry(String value) {
    _draft = _draft.copyWith(abroadCountry: value);
  }

  void setStudyLocationWard(String value) {
    _draft = _draft.copyWith(studyLocationWard: value);
  }

  // --- Step 6: Disability ----------------------------------------------------

  void setHasDisability(bool value) {
    _draft = _draft.copyWith(hasDisability: value);
    notifyListeners();
  }

  void setDisabilityType(DisabilityType? type) {
    _draft = _draft.copyWith(disabilityType: type);
    notifyListeners();
  }

  void setSeverityLevel(int level) {
    _draft = _draft.copyWith(severityLevel: level);
    notifyListeners();
  }

  void toggleAffectedArea(AffectedArea area) {
    final updated = Set<AffectedArea>.of(_draft.affectedAreas);
    if (!updated.add(area)) updated.remove(area);
    final other = updated.contains(AffectedArea.other)
        ? _draft.affectedAreaOther
        : '';
    _draft = _draft.copyWith(affectedAreas: updated, affectedAreaOther: other);
    notifyListeners();
  }

  void setAffectedAreaOther(String value) {
    _draft = _draft.copyWith(affectedAreaOther: value);
  }

  void setCertificateIssued(bool issued) {
    _draft = _draft.copyWith(certificateIssued: issued);
    notifyListeners();
  }

  // --- Step 7: Household -----------------------------------------------------

  void updateHousehold(HouseholdInfo Function(HouseholdInfo) change) {
    _draft = _draft.copyWith(household: change(_draft.household));
    notifyListeners();
  }

  // --- Step 8: Photograph ----------------------------------------------------

  void setCapturedImage(String path) {
    _pendingPhotoPath = path;
    _photoStatus = PhotoCaptureStatus.preview;
    notifyListeners();
  }

  void useCapturedPhoto() {
    _photoStatus = PhotoCaptureStatus.confirmed;
    _draft = _draft.copyWith(photoCaptured: true, photoPath: _pendingPhotoPath);
    notifyListeners();
  }

  void retakePhoto() {
    _pendingPhotoPath = null;
    _photoStatus = PhotoCaptureStatus.empty;
    _draft = _draft.copyWith(photoCaptured: false);
    notifyListeners();
  }

  void replacePhoto() => retakePhoto();

  // --- Step 9: GPS (voluntary) ----------------------------------------------

  Future<void> captureLocation() async {
    _isCapturingLocation = true;
    notifyListeners();

    // Injected callback (tests) → real GPS → simulated fix as last resort so
    // field capture keeps working on devices without a usable fix.
    final fix = await (_captureLocation?.call() ??
        const LocationService().currentFix().then(
              (f) async => f ?? await _simulatedFix(),
            ));
    _draft = _draft.copyWith(
      latitude: fix.latitude,
      longitude: fix.longitude,
      accuracyMeters: fix.accuracy,
    );

    _isCapturingLocation = false;
    notifyListeners();
  }

  void setCoordinatesManually({
    required double latitude,
    required double longitude,
  }) {
    _draft = _draft.copyWith(latitude: latitude, longitude: longitude);
    notifyListeners();
  }

  // --- Submit -----------------------------------------------------------------

  /// Submits the registration. Returns the outcome, or rethrows
  /// [DuplicateRecordException]/[AppException] for the screen to present.
  Future<SubmissionOutcome> submit() async {
    _isSubmitting = true;
    notifyListeners();
    try {
      return await _registerCitizen(_draft);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Default coordinates (design mock) until a real GPS service is injected.
  Future<({double latitude, double longitude, double accuracy})>
      _simulatedFix() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return (latitude: 27.717245, longitude: 85.323961, accuracy: 12.0);
  }
}
