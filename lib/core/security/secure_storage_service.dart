import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Hardware-backed key-value storage for secrets (doc §4.2: "JWT stored in
/// flutter_secure_storage — Keystore on Android, Keychain on iOS").
class SecureStorageService {
  const SecureStorageService();

  static const _storage = FlutterSecureStorage();

  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';

  /// JSON-encoded [UserAccount] cached alongside the tokens so the session
  /// (role, jurisdiction) can be restored synchronously on app relaunch,
  /// without a network round trip. A real backend still owns the source of
  /// truth — this cache is only ever written right after a successful
  /// login/refresh, never trusted blindly beyond that.
  static const String userKey = 'current_user';

  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  Future<String?> read(String key) => _storage.read(key: key);

  Future<void> delete(String key) => _storage.delete(key: key);

  Future<void> clearTokens() async {
    await delete(accessTokenKey);
    await delete(refreshTokenKey);
    await delete(userKey);
  }
}
