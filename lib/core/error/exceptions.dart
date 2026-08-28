class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => 'AppException: $message';
}

/// Device could not reach the server (offline, DNS, timeout).
class NetworkException extends AppException {
  const NetworkException([super.message = 'No network connection.']);
}

/// Server responded with an error status.
class ServerException extends AppException {
  const ServerException(super.message, {this.statusCode});

  final int? statusCode;
}

/// A record with the same citizenship/NID already exists (doc §9.2 hard stop).
class DuplicateRecordException extends AppException {
  const DuplicateRecordException(
      [super.message = 'A citizen with this citizenship number already exists.']);
}
