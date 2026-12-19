import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/dio_error_mapper.dart';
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
    int? cafeId,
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
  }) {
    return guardRemote(() async {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.login,
        data: {'email': email, 'password': password, 'role': role.apiValue},
      );
      return _parseAuthResponse(response.data);
    });
  }

  @override
  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    int? cafeId,
  }) {
    return guardRemote(() async {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.register,
        data: {
          'name': name,
          'email': email,
          'password': password,
          'role': role.apiValue,
          'cafe_id': ?cafeId,
        },
      );
      return _parseAuthResponse(response.data);
    });
  }

  AuthUser _parseAuthResponse(dynamic data) {
    if (data is! Map<String, dynamic> ||
        data['user'] is! Map<String, dynamic> ||
        data['token'] is! String) {
      throw const ServerException('Unexpected sign-in response from server.');
    }
    final user = data['user'] as Map<String, dynamic>;
    return AuthUser(
      id: user['id'].toString(),
      email: (user['email'] as String?) ?? '',
      name: (user['name'] as String?) ?? '',
      role: UserRoleLabel.fromApi(user['role'] as String?),
      cafeId: (user['cafe_id'] as num?)?.toInt(),
      token: data['token'] as String,
    );
  }
}
