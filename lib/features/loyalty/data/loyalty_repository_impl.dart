import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';
import '../domain/loyalty_repository.dart';

class LoyaltyRepositoryImpl implements LoyaltyRepository {
  @override
  Future<Either<Failure, int>> getStampCount() async {
    return const Right(4);
  }
}
