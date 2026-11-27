/// Cross-cutting configuration flags and keys.
class AppConstants {
  AppConstants._();

  /// Bump to re-run the seed loader on next launch (dev convenience).
  /// v2: Kathmandu Metropolitan City rebrand + ward POIs + citizen GPS.
  /// v3: real 32-ward structure (was a fictional 9), real OSM ward boundary
  /// geometry (was hand-drawn placeholder shapes).
  /// v4: demo login credentials replaced with the 4 official RBAC test
  /// accounts (one per role, including a new CENTRAL_ADMIN account).
  static const int seedVersion = 4;

  /// The mock server injects a synthetic version conflict on every Nth
  /// synced record so the Local Body conflict-resolution UI is testable
  /// without a real concurrent editor. Set to 0 to disable.
  static const int mockConflictEvery = 6;

  /// Simulated network latency bounds for the mock API.
  static const int mockLatencyMinMs = 200;
  static const int mockLatencyMaxMs = 600;
}
