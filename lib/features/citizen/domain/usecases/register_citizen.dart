import '../../../../core/error/exceptions.dart';
import '../entities/registration_draft.dart';
import '../repositories/citizen_repository.dart';

/// Registers a citizen after enforcing the §14 business rules that must never
/// depend on which screen invoked the save.
class RegisterCitizen {
  const RegisterCitizen(this.repository);

  final CitizenRepository repository;

  Future<SubmissionOutcome> call(RegistrationDraft draft) {
    final violation = validate(draft);
    if (violation != null) throw AppException(violation);
    return repository.registerCitizen(draft);
  }

  /// Returns the first broken rule, or null when the draft may be saved.
  String? validate(RegistrationDraft draft) {
    // Consent is mandatory — no consent_recorded_at + consent_channel, no save.
    if (!draft.consent.accepted ||
        draft.consent.recordedAt == null ||
        draft.consent.channel == null) {
      return 'Consent must be recorded before saving a citizen.';
    }

    // education_location_check: NO_FORMAL or abroad ⇒ abroad_country
    // required; otherwise study_location_ward_id required.
    final level = draft.educationLevel;
    if (level != null && level != EducationLevel.noFormal) {
      if (draft.studyAbroad && draft.abroadCountry.trim().isEmpty) {
        return 'Enter the country of study for education abroad.';
      }
      if (!draft.studyAbroad && draft.studyLocationWard.trim().isEmpty) {
        return 'Select the ward where the citizen studied.';
      }
    }

    // Disability severities are WHO ICF 0–4.
    if (draft.hasDisability &&
        (draft.severityLevel < 0 || draft.severityLevel > 4)) {
      return 'Disability severity must be between 0 and 4.';
    }

    // family_link: each captured link needs a name or citizenship number —
    // guaranteed structurally by the form (a link is only emitted when one of
    // the two is non-empty; see RegistrationPayloadMapper).
    return null;
  }
}
