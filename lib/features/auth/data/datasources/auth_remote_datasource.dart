import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/user_entity.dart';

abstract class AuthRemoteDatasource {
  Future<UserEntity> login({required String email, required String password});

  Future<UserEntity> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  });
}

class AuthRemoteDatasourceImpl implements AuthRemoteDatasource {
  const AuthRemoteDatasourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<UserEntity> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.authLogin,
        data: {'email': email, 'password': password},
      );
      return _parseAuthResponse(
        response.data,
        fallbackEmail: email,
        fallbackName: email.split('@').first,
        fallbackRole: UserRole.customer,
      );
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(e.toString());
    }
  }

  @override
  Future<UserEntity> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.authRegister,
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

  UserEntity _parseAuthResponse(
    dynamic raw, {
    required String fallbackEmail,
    required String fallbackName,
    required UserRole fallbackRole,
  }) {
    final root = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    final payload = root['data'] is Map<String, dynamic>
        ? root['data'] as Map<String, dynamic>
        : root;

    final userMap = payload['user'] is Map<String, dynamic>
        ? payload['user'] as Map<String, dynamic>
        : payload;

    final token = (payload['token'] ?? root['token']) as String?;

    return UserEntity(
      id: (userMap['id'] ?? '').toString(),
      name: (userMap['name'] as String?) ?? fallbackName,
      email: (userMap['email'] as String?) ?? fallbackEmail,
      role: UserRoleX.fromApi(
        (userMap['role'] as String?) ?? fallbackRole.apiValue,
      ),
      token: token,
    );
  }

  ServerException _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ServerException(
          'Request timed out. Make sure the FortBite server is running.',
        );
      case DioExceptionType.connectionError:
        return const ServerException(
          'Unable to reach FortBite server at 10.0.2.2:3000.',
        );
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final data = e.response?.data;
        final message =
            data is Map<String, dynamic> && data['message'] is String
            ? data['message'] as String
            : 'Authentication failed (HTTP $statusCode).';
        return ServerException(message, statusCode);
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.unknown:
        return ServerException(
          e.message ?? 'Unexpected network error during authentication.',
        );
    }
  }
}
