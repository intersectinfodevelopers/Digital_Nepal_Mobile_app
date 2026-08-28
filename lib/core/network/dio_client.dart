import 'package:dio/dio.dart';

import '../config/api_endpoints.dart';
import '../error/exceptions.dart';
import 'interceptors/auth_interceptor.dart';

/// Thin wrapper around dio configured for the platform API: base URL, JSON,
/// bearer-token interceptor, and error mapping to typed [AppException]s so
/// callers never handle raw [DioException]s.
class DioClient {
  DioClient({Dio? dio})
      : _dio = dio ??
            (Dio(
              BaseOptions(
                baseUrl: ApiEndpoints.baseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 30),
                headers: {'Content-Type': 'application/json'},
              ),
            )..interceptors.add(AuthInterceptor()));

  final Dio _dio;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    return _run(() async {
      final response =
          await _dio.get<Map<String, dynamic>>(path, queryParameters: query);
      return response.data ?? const {};
    });
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Object? body,
  }) async {
    return _run(() async {
      final response = await _dio.post<Map<String, dynamic>>(path, data: body);
      return response.data ?? const {};
    });
  }

  Future<T> _run<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      switch (e.type) {
        case DioExceptionType.connectionError:
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          throw const NetworkException();
        case DioExceptionType.badResponse:
          final code = e.response?.statusCode;
          if (code == 409) throw const DuplicateRecordException();
          throw ServerException(
            'Server error (${code ?? 'unknown'})',
            statusCode: code,
          );
        default:
          throw AppException(e.message ?? 'Unexpected network error');
      }
    }
  }
}
