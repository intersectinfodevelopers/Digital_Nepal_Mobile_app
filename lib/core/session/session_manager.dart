import 'package:flutter/foundation.dart';

import '../../data/models/user_account.dart';
import '../security/secure_storage_service.dart';

/// Holds the signed-in user for the lifetime of the session.
///
/// Tokens live in [SecureStorageService]; the user/role/jurisdiction live here
/// so role gating and jurisdiction scoping are synchronous reads. Listeners
/// (nav shell, dashboards) rebuild on sign-in/out.
class SessionManager extends ChangeNotifier {
  SessionManager({SecureStorageService storage = const SecureStorageService()})
      : _storage = storage;

  final SecureStorageService _storage;

  UserAccount? _user;
  UserAccount? get currentUser => _user;
  bool get isSignedIn => _user != null;

  Future<void> signIn(AuthResponse auth) async {
    await _storage.write(SecureStorageService.accessTokenKey, auth.accessToken);
    await _storage.write(
        SecureStorageService.refreshTokenKey, auth.refreshToken);
    _user = auth.user;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _storage.clearTokens();
    _user = null;
    notifyListeners();
  }

  /// Sets the user without touching secure storage (no plugins in unit tests).
  @visibleForTesting
  void debugSetUser(UserAccount? user) {
    _user = user;
    notifyListeners();
  }
}
