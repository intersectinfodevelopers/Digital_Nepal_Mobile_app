/// REST endpoint catalogue from the Digital Nepal concept document (Part 6).
///
/// [baseUrl] is a placeholder until the municipality server is provisioned —
/// change it in one place and every datasource follows.
class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = 'https://api.example.com';
  static const String apiPrefix = '/api/v1';

  // --- Auth (6.2) ---------------------------------------------------------
  static const String login = '$apiPrefix/auth/login';
  static const String refresh = '$apiPrefix/auth/refresh';
  static const String logout = '$apiPrefix/auth/logout';

  // --- Citizens (6.3) -----------------------------------------------------
  static const String citizens = '$apiPrefix/citizens';

  // --- Sync & offline (6.6) ----------------------------------------------
  static const String syncSubmit = '$apiPrefix/sync/submit';
  static String syncBatchStatus(String batchId) =>
      '$apiPrefix/sync/batch/$batchId/status';

  static const String health = '$apiPrefix/health';
}
