import 'package:dio/dio.dart';

import '../../security/secure_storage_service.dart';

/// Attaches `Authorization: Bearer <jwt>` to every outgoing request (doc §6.1:
/// all endpoints require the bearer header). Token is read from secure storage
/// on each request so a refreshed token is picked up automatically.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({SecureStorageService storage = const SecureStorageService()})
      : _storage = storage;

  final SecureStorageService _storage;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _storage.read(SecureStorageService.accessTokenKey);
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }
}
