import 'package:hive/hive.dart';

import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/user_entity.dart';

abstract class AuthLocalDatasource {
  Future<void> saveSession(UserEntity user);
  Future<UserEntity?> getSavedUser();
  Future<void> clearSession();
}

class AuthLocalDatasourceImpl implements AuthLocalDatasource {
  const AuthLocalDatasourceImpl(this._prefsBox);

  final Box<dynamic> _prefsBox;

  static const String tokenKey = 'auth_token';
  static const String userIdKey = 'user_id';
  static const String userNameKey = 'user_name';
  static const String userEmailKey = 'user_email';
  static const String userRoleKey = 'user_role';

  @override
  Future<void> saveSession(UserEntity user) async {
    try {
      await _prefsBox.put(tokenKey, user.token ?? '');
      await _prefsBox.put(userIdKey, user.id);
      await _prefsBox.put(userNameKey, user.name);
      await _prefsBox.put(userEmailKey, user.email);
      await _prefsBox.put(userRoleKey, user.role.apiValue);
    } catch (e) {
      throw CacheException('Failed to persist user session: $e');
    }
  }

  @override
  Future<UserEntity?> getSavedUser() async {
    try {
      final token = _prefsBox.get(tokenKey) as String?;
      final roleRaw = _prefsBox.get(userRoleKey) as String?;
      if (token == null ||
          token.isEmpty ||
          roleRaw == null ||
          roleRaw.isEmpty) {
        return null;
      }

      return UserEntity(
        id: (_prefsBox.get(userIdKey) as String?) ?? '',
        name: (_prefsBox.get(userNameKey) as String?) ?? 'Galle Explorer',
        email: (_prefsBox.get(userEmailKey) as String?) ?? '',
        role: UserRoleX.fromApi(roleRaw),
        token: token,
      );
    } catch (e) {
      throw CacheException('Failed to read saved user session: $e');
    }
  }

  @override
  Future<void> clearSession() async {
    try {
      await _prefsBox.deleteAll([
        tokenKey,
        userIdKey,
        userNameKey,
        userEmailKey,
        userRoleKey,
      ]);
    } catch (e) {
      throw CacheException('Failed to clear user session: $e');
    }
  }
}
