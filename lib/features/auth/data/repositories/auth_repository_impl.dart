import 'package:fpdart/fpdart.dart';
import 'package:hive/hive.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.networkInfo,
    required this.prefsBox,
  });

  final AuthRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;
  final Box<dynamic> prefsBox;

  static const String _emailKey = 'auth_user_email';
  static const String _nameKey = 'auth_user_name';
  static const String _roleKey = 'auth_user_role';
  static const String _idKey = 'auth_user_id';
  static const String _tokenKey = 'auth_user_token';

  Future<void> _persistSession(AuthUser user) async {
    await prefsBox.put(_idKey, user.id);
    await prefsBox.put(_emailKey, user.email);
    await prefsBox.put(_nameKey, user.name);
    await prefsBox.put(_roleKey, user.role.apiValue);
    if (user.token != null) {
      await prefsBox.put(_tokenKey, user.token);
    }
  }

  @override
  Future<Either<Failure, AuthUser>> login({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('Connect to the internet to sign in.'));
    }
    try {
      final user = await remoteDataSource.login(
        email: email,
        password: password,
        role: role,
      );
      await _persistSession(user);
      return Right(user);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, e.statusCode));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, AuthUser>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('Connect to the internet to register.'));
    }
    try {
      final user = await remoteDataSource.register(
        name: name,
        email: email,
        password: password,
        role: role,
      );
      await _persistSession(user);
      return Right(user);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, e.statusCode));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Unit>> logout() async {
    await prefsBox.deleteAll([
      _idKey,
      _emailKey,
      _nameKey,
      _roleKey,
      _tokenKey,
    ]);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, AuthUser?>> getCurrentUser() async {
    final email = prefsBox.get(_emailKey) as String?;
    if (email == null) return const Right(null);
    final roleRaw = prefsBox.get(_roleKey) as String?;
    final role = roleRaw == UserRole.vendorAdmin.apiValue
        ? UserRole.vendorAdmin
        : UserRole.customer;
    return Right(
      AuthUser(
        id: (prefsBox.get(_idKey) as String?) ?? '',
        email: email,
        name: (prefsBox.get(_nameKey) as String?) ?? email,
        role: role,
        token: prefsBox.get(_tokenKey) as String?,
      ),
    );
  }
}
