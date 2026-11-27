import 'dart:convert';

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
    await _storage.write(
        SecureStorageService.userKey, jsonEncode(auth.user.toMap()));
    _user = auth.user;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _storage.clearTokens();
    _user = null;
    notifyListeners();
  }

  /// Restores a previously signed-in session from secure storage so a fresh
  /// app launch doesn't force a re-login every time (the mobile equivalent
  /// of "auth state survives a page refresh"). Call once at startup, before
  /// the first route is built, so every route guard sees the real state —
  /// never a `null` window that would look identical to "logged out".
  ///
  /// This trusts the locally cached user record rather than re-validating
  /// the token against a server (there is no real server yet). When
  /// `HttpRemoteApi` is wired in, this is the seam to add a `GET /auth/me`
  /// call with the stored access token, so a revoked/expired session is
  /// caught instead of silently resuming from a stale local cache.
  Future<bool> restoreSession() async {
    final token = await _storage.read(SecureStorageService.accessTokenKey);
    final userJson = await _storage.read(SecureStorageService.userKey);
    if (token == null || token.isEmpty || userJson == null) return false;
    try {
      final map = jsonDecode(userJson) as Map<String, dynamic>;
      _user = UserAccount.fromMap(map);
      notifyListeners();
      return true;
    } catch (_) {
      // Corrupt cache — treat as signed out rather than crash on launch.
      await _storage.clearTokens();
      return false;
    }
  }

  /// Sets the user without touching secure storage (no plugins in unit tests).
  @visibleForTesting
  void debugSetUser(UserAccount? user) {
    _user = user;
    notifyListeners();
  }
}
