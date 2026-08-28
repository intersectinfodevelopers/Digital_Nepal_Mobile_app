import '../entities/registration_draft.dart';

/// How a registration was persisted (doc §7.2 steps 8–9).
enum SubmissionOutcome {
  /// Online: sent straight to the server and confirmed.
  syncedOnline,

  /// Offline: stored locally with sync_status=pending; the sync engine will
  /// push it when connectivity returns.
  queuedOffline,
}

abstract class CitizenRepository {
  /// Persists a completed registration draft. Throws
  /// [DuplicateRecordException] on a citizenship-number duplicate (hard stop).
  Future<SubmissionOutcome> registerCitizen(RegistrationDraft draft);
}
