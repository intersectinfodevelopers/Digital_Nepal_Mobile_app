import 'package:flutter/foundation.dart';

import '../../../../core/constants/enums.dart';
import '../../domain/entities/registration_draft.dart';
import '../../../../shared/widgets/photo_capture_card.dart';

/// Drives the multi-step offline citizen-registration wizard.
///
/// Owns the [RegistrationDraft] (the form data) plus transient UI state — the
/// current step, photo-capture stage and busy flags — and exposes intent
/// methods the step widgets call. State changes are broadcast via
/// [ChangeNotifier] so the host rebuilds with `ListenableBuilder`.
///
/// Persistence and location are injected as plain callbacks so the controller
/// stays free of plugin imports: the offline build wires no-op/simulated
/// implementations today, and the online build can pass real datasource and
/// `LocationService` calls later without changing this class.
class CitizenRegistrationController extends ChangeNotifier {
  CitizenRegistrationController({
    Future<void> Function(RegistrationDraft draft)? onSaveDraft,
    Future<({double latitude, double longitude, double accuracy})> Function()?
        captureLocation,
  })  : _onSaveDraft = onSaveDraft,
        _captureLocation = captureLocation;

  final Future<void> Function(RegistrationDraft draft)? _onSaveDraft;
  final Future<({double latitude, double longitude, double accuracy})>
      Function()? _captureLocation;

  static const int totalSteps = 4;
  static const List<String> stepLabels = [
    'Disability',
    'Photograph',
    'Education',
    'Location',
  ];

  RegistrationDraft _draft = const RegistrationDraft();
  RegistrationDraft get draft => _draft;

  int _currentStep = 0;
  int get currentStep => _currentStep;
  bool get isFirstStep => _currentStep == 0;
  bool get isLastStep => _currentStep == totalSteps - 1;

  PhotoCaptureStatus _photoStatus = PhotoCaptureStatus.empty;
  PhotoCaptureStatus get photoStatus => _photoStatus;

  bool _isCapturingLocation = false;
  bool get isCapturingLocation => _isCapturingLocation;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  // --- Navigation --------------------------------------------------------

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

  // --- Step 1: Disability Information ------------------------------------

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
    _draft = _draft.copyWith(affectedAreas: updated);
    notifyListeners();
  }

  void setCertificateIssued(bool issued) {
    _draft = _draft.copyWith(certificateIssued: issued);
    notifyListeners();
  }

  // --- Step 2: Citizen Photograph ---------------------------------------

  /// Stand-in for taking/uploading a photo. Wire a camera/gallery plugin
  /// (e.g. image_picker) here and store the returned file path on the draft.
  void takePhoto() {
    _photoStatus = PhotoCaptureStatus.preview;
    notifyListeners();
  }

  void useCapturedPhoto() {
    _photoStatus = PhotoCaptureStatus.confirmed;
    _draft = _draft.copyWith(photoCaptured: true);
    notifyListeners();
  }

  void retakePhoto() {
    _photoStatus = PhotoCaptureStatus.empty;
    _draft = _draft.copyWith(photoCaptured: false);
    notifyListeners();
  }

  void replacePhoto() {
    _photoStatus = PhotoCaptureStatus.empty;
    _draft = _draft.copyWith(photoCaptured: false);
    notifyListeners();
  }

  // --- Step 3: Education Details -----------------------------------------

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

  // --- Step 4: GPS & Map -------------------------------------------------

  Future<void> captureLocation() async {
    _isCapturingLocation = true;
    notifyListeners();

    final fix = await (_captureLocation?.call() ?? _simulatedFix());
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

  // --- Submit ------------------------------------------------------------

  /// Saves the draft to the offline queue. Returns true on success.
  Future<bool> submit() async {
    _isSubmitting = true;
    notifyListeners();

    _draft = _draft.copyWith(syncStatus: SyncStatus.pending);
    if (_onSaveDraft != null) {
      await _onSaveDraft(_draft);
    }

    _isSubmitting = false;
    notifyListeners();
    return true;
  }

  /// Default coordinates (matching the design mock) used until a real GPS
  /// service is injected.
  Future<({double latitude, double longitude, double accuracy})>
      _simulatedFix() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return (latitude: 27.717245, longitude: 85.323961, accuracy: 12.0);
  }
}
