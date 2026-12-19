import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/storage/hive_boxes.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

final authRemoteDatasourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl(ref.watch(dioProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remoteDataSource: ref.watch(authRemoteDatasourceProvider),
    networkInfo: ref.watch(networkInfoProvider),
    prefsBox: HiveBoxes.userPreferences,
  );
});

/// Session state: `null` means signed out (show the sign-in screen).
class AuthNotifier extends AsyncNotifier<AuthUser?> {
  @override
  Future<AuthUser?> build() async {
    final result = await ref.read(authRepositoryProvider).getCurrentUser();
    return result.fold((_) => null, (user) => user);
  }

  /// Returns an error message, or null on success. The screen owns its
  /// loading indicator so the auth gate does not unmount the form mid-request.
  Future<String?> _apply(Future<Either<Failure, AuthUser>> request) async {
    final result = await request;
    return result.fold(
      (failure) => failure.message,
      (user) {
        state = AsyncData(user);
        return null;
      },
    );
  }

  Future<String?> login({
    required String email,
    required String password,
    required UserRole role,
  }) {
    return _apply(
      ref.read(authRepositoryProvider).login(email: email, password: password, role: role),
    );
  }

  Future<String?> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    int? cafeId,
  }) {
    return _apply(
      ref
          .read(authRepositoryProvider)
          .register(name: name, email: email, password: password, role: role, cafeId: cafeId),
    );
  }

  Future<String?> continueAsGuest() {
    return _apply(ref.read(authRepositoryProvider).continueAsGuest());
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthUser?>(
  AuthNotifier.new,
);

/// The signed-in user (or guest). Screens behind the auth gate can rely on it.
final currentUserProvider = Provider<AuthUser>((ref) {
  return ref.watch(authProvider).value ?? const AuthUser.guest();
});
