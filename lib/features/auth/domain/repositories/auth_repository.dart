import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/auth_user.dart';

abstract class AuthRepository {
  Future<Either<Failure, AuthUser>> login({
    required String email,
    required String password,
    required UserRole role,
  });

  Future<Either<Failure, AuthUser>> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    int? cafeId,
  });

  Future<Either<Failure, AuthUser>> continueAsGuest();

  Future<Either<Failure, Unit>> logout();

  Future<Either<Failure, AuthUser?>> getCurrentUser();
}
