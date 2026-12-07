import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';
import '../domain/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  @override
  Future<Either<Failure, String>> signIn({
    required String email,
    required String password,
  }) async {
    return const Left(ServerFailure('Auth endpoint not yet wired.'));
  }

  @override
  Future<Either<Failure, Unit>> signOut() async {
    return const Right(unit);
  }
}
