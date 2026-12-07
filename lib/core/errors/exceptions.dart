/// Base exception for data-layer errors before mapping to domain [Failure]s.
abstract class AppException implements Exception {
  const AppException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => '$runtimeType(message: $message, statusCode: $statusCode)';
}

class ServerException extends AppException {
  const ServerException([
    super.message = 'An unexpected server error occurred.',
    int? statusCode,
  ]) : super(statusCode: statusCode);
}

class CacheException extends AppException {
  const CacheException([
    super.message = 'Failed to access local offline cache.',
  ]);
}

class NetworkException extends AppException {
  const NetworkException([
    super.message = 'No internet connection available.',
  ]);
}
