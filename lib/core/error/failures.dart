/// Typed failures mapped from the architecture error catalog (ERR_*).
///
/// The mock API throws these directly; `HttpRemoteApi` will map the server's
/// ERR_* codes onto the same types, so blocs and screens never change when
/// the real backend is wired in.
library;

class AppFailure implements Exception {
  const AppFailure(this.code, this.message);

  /// Wire error code, e.g. `ERR_DUPLICATE_NID`.
  final String code;

  /// Human-readable message safe to surface in the snackbar.
  final String message;

  @override
  String toString() => '$code: $message';
}

// ---- auth -----------------------------------------------------------------

class AuthInvalidCredentialsFailure extends AppFailure {
  const AuthInvalidCredentialsFailure()
      : super('ERR_AUTH_INVALID_CREDENTIALS', 'Invalid username or password.');
}

class AuthAccountLockedFailure extends AppFailure {
  const AuthAccountLockedFailure()
      : super('ERR_AUTH_ACCOUNT_LOCKED',
            'Account locked after repeated failed sign-ins. Contact your administrator.');
}

class AuthSessionExpiredFailure extends AppFailure {
  const AuthSessionExpiredFailure()
      : super('ERR_AUTH_SESSION_EXPIRED', 'Session expired. Sign in again.');
}

// ---- citizens ---------------------------------------------------------------

class DuplicateNidFailure extends AppFailure {
  const DuplicateNidFailure()
      : super('ERR_DUPLICATE_NID',
            'A citizen with this National ID is already registered.');
}

class DuplicateCitizenshipFailure extends AppFailure {
  const DuplicateCitizenshipFailure()
      : super('ERR_DUPLICATE_CITIZENSHIP',
            'A citizen with this citizenship number is already registered.');
}

class MissingConsentFailure extends AppFailure {
  const MissingConsentFailure()
      : super('ERR_MISSING_CONSENT',
            'Consent must be recorded before saving a citizen.');
}

class CitizenNotFoundFailure extends AppFailure {
  const CitizenNotFoundFailure()
      : super('ERR_CITIZEN_NOT_FOUND', 'Citizen record not found.');
}

// ---- workflows ---------------------------------------------------------------

class SelfApprovalFailure extends AppFailure {
  const SelfApprovalFailure()
      : super('ERR_SELF_APPROVAL',
            'An edit cannot be approved by the person who submitted it.');
}

class IdCardNotEligibleFailure extends AppFailure {
  const IdCardNotEligibleFailure()
      : super('ERR_ID_CARD_NOT_ELIGIBLE',
            'The citizen has no eligible result for this card type.');
}

class InvalidStateTransitionFailure extends AppFailure {
  const InvalidStateTransitionFailure(String detail)
      : super('ERR_INVALID_STATE_TRANSITION', detail);
}

class GrievanceReopenWindowFailure extends AppFailure {
  const GrievanceReopenWindowFailure()
      : super('ERR_GRIEVANCE_REOPEN_WINDOW',
            'A grievance can only be reopened within 30 days of closure.');
}

class NotFoundFailure extends AppFailure {
  const NotFoundFailure([String what = 'Record'])
      : super('ERR_NOT_FOUND', '$what not found.');
}

class WardOutOfJurisdictionFailure extends AppFailure {
  const WardOutOfJurisdictionFailure()
      : super('ERR_FORBIDDEN_JURISDICTION',
            'This ward is outside your assigned jurisdiction.');
}

// ---- transport ---------------------------------------------------------------

class NetworkFailure extends AppFailure {
  const NetworkFailure()
      : super('ERR_NETWORK', 'No network connection. Saved locally instead.');
}

class ServerFailure extends AppFailure {
  const ServerFailure([String message = 'Server error. Try again later.'])
      : super('ERR_SERVER', message);
}
