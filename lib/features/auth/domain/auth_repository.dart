import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';

abstract class AuthRepository {
  Future<Either<Failure, String>> signIn({
    required String email,
    required String password,
  });

  Future<Either<Failure, Unit>> signOut();
}
