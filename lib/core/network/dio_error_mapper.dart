import 'package:dio/dio.dart';

import '../errors/exceptions.dart';
import '../errors/failures.dart';

/// Converts transport-level Dio errors into the app's typed exceptions.
AppException mapDioException(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
      return const NetworkException(
        'Cannot reach the FortBite server. Check your connection.',
      );
    case DioExceptionType.badResponse:
      final statusCode = e.response?.statusCode;
      final data = e.response?.data;
      final body = data is Map<String, dynamic> ? data : null;
      final message = body?['message'] is String
          ? body!['message'] as String
          : 'Server returned status $statusCode.';
      if (statusCode == 401) return UnauthorizedException(message);
      if (statusCode == 409) {
        final serverData = body?['data'];
        return ConflictException(
          message,
          serverData: serverData is Map<String, dynamic> ? serverData : null,
        );
      }
      return ServerException(message, statusCode);
    case DioExceptionType.cancel:
    case DioExceptionType.badCertificate:
    case DioExceptionType.transformTimeout:
    case DioExceptionType.unknown:
      return ServerException(e.message ?? 'Unexpected network failure.');
  }
}

/// Runs a remote call, mapping Dio and parsing errors to [AppException]s.
Future<T> guardRemote<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    throw mapDioException(e);
  } on AppException {
    rethrow;
  } catch (e) {
    throw ServerException('Unexpected response from server: $e');
  }
}

/// Maps a typed exception to the matching domain [Failure].
Failure failureFromException(AppException e) {
  return switch (e) {
    NetworkException() => NetworkFailure(e.message),
    UnauthorizedException() => AuthFailure(e.message),
    ConflictException() => ConflictFailure(e.message),
    CacheException() => CacheFailure(e.message),
    _ => ServerFailure(e.message, e.statusCode),
  };
}

List<dynamic> extractList(dynamic data, String resource) {
  if (data is List) return data;
  if (data is Map<String, dynamic> && data['data'] is List) {
    return data['data'] as List;
  }
  throw ServerException('Unexpected response format for $resource.');
}

Map<String, dynamic> extractMap(dynamic data, String resource) {
  if (data is Map<String, dynamic>) {
    final nested = data['data'];
    if (nested is Map<String, dynamic>) return nested;
    return data;
  }
  throw ServerException('Unexpected response format for $resource.');
}
