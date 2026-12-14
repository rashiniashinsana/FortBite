import 'package:dio/dio.dart';

import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/auth_user.dart';

abstract class AuthRemoteDataSource {
  Future<AuthUser> login({
    required String email,
    required String password,
    required UserRole role,
  });

  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  });
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/v1/auth/login',
        data: {'email': email, 'password': password, 'role': role.apiValue},
      );
      return _parseAuthResponse(
        response.data,
        fallbackEmail: email,
        fallbackName: email.split('@').first,
        fallbackRole: role,
      );
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(e.toString());
    }
  }

  @override
  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/api/v1/auth/register',
        data: {
          'name': name,
          'email': email,
          'password': password,
          'role': role.apiValue,
        },
      );
      return _parseAuthResponse(
        response.data,
        fallbackEmail: email,
        fallbackName: name,
        fallbackRole: role,
      );
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(e.toString());
    }
  }

  AuthUser _parseAuthResponse(
    dynamic data, {
    required String fallbackEmail,
    required String fallbackName,
    required UserRole fallbackRole,
  }) {
    final map = data is Map<String, dynamic> ? data : const <String, dynamic>{};
    final userMap = map['user'] is Map<String, dynamic>
        ? map['user'] as Map<String, dynamic>
        : map;
    final rawRole = (userMap['role'] as String?) ?? fallbackRole.apiValue;
    final parsedRole = rawRole == UserRole.vendorAdmin.apiValue
        ? UserRole.vendorAdmin
        : UserRole.customer;

    return AuthUser(
      id: (userMap['id'] ?? '').toString(),
      email: (userMap['email'] as String?) ?? fallbackEmail,
      name: (userMap['name'] as String?) ?? fallbackName,
      role: parsedRole,
      token: map['token'] as String?,
    );
  }

  AppException _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return NetworkException(e.message ?? 'Network connection error.');
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final data = e.response?.data;
        final message =
            data is Map<String, dynamic> && data['message'] is String
            ? data['message'] as String
            : 'Authentication failed (status $statusCode).';
        return ServerException(message, statusCode);
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.unknown:
        return ServerException(
          e.message ?? 'Unexpected authentication failure.',
        );
    }
  }
}
