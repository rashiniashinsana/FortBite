import 'package:fpdart/fpdart.dart';
import 'package:hive/hive.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/storage/hive_boxes.dart';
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

  static const String _idKey = 'auth_user_id';
  static const String _emailKey = 'auth_user_email';
  static const String _nameKey = 'auth_user_name';
  static const String _roleKey = 'auth_user_role';
  static const String _cafeIdKey = 'auth_user_cafe_id';
  static const String _tokenKey = HiveBoxes.authTokenKey;

  Future<void> _persistSession(AuthUser user) async {
    await prefsBox.putAll({
      _idKey: user.id,
      _emailKey: user.email,
      _nameKey: user.name,
      _roleKey: user.role.apiValue,
      _cafeIdKey: user.cafeId,
      _tokenKey: user.token,
    });
  }

  Future<Either<Failure, AuthUser>> _authenticate(
    Future<AuthUser> Function() call,
    String offlineMessage,
  ) async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure(offlineMessage));
    }
    try {
      final user = await call();
      await _persistSession(user);
      return Right(user);
    } on UnauthorizedException catch (e) {
      return Left(AuthFailure(e.message));
    } on AppException catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, AuthUser>> login({
    required String email,
    required String password,
    required UserRole role,
  }) {
    return _authenticate(
      () => remoteDataSource.login(email: email, password: password, role: role),
      'Connect to the internet to sign in, or continue in Offline Guest Mode.',
    );
  }

  @override
  Future<Either<Failure, AuthUser>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    int? cafeId,
  }) {
    return _authenticate(
      () => remoteDataSource.register(
        name: name,
        email: email,
        password: password,
        role: role,
        cafeId: cafeId,
      ),
      'Connect to the internet to create an account.',
    );
  }

  @override
  Future<Either<Failure, AuthUser>> continueAsGuest() async {
    const guest = AuthUser.guest();
    try {
      await _persistSession(guest);
      return const Right(guest);
    } catch (e) {
      return Left(CacheFailure('Could not start guest mode: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> logout() async {
    await prefsBox.deleteAll([_idKey, _emailKey, _nameKey, _roleKey, _cafeIdKey, _tokenKey]);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, AuthUser?>> getCurrentUser() async {
    final id = prefsBox.get(_idKey);
    if (id is! String || id.isEmpty) return const Right(null);
    if (id == guestUserId) return const Right(AuthUser.guest());

    return Right(
      AuthUser(
        id: id,
        email: (prefsBox.get(_emailKey) as String?) ?? '',
        name: (prefsBox.get(_nameKey) as String?) ?? '',
        role: UserRoleLabel.fromApi(prefsBox.get(_roleKey) as String?),
        cafeId: prefsBox.get(_cafeIdKey) as int?,
        token: prefsBox.get(_tokenKey) as String?,
      ),
    );
  }
}
