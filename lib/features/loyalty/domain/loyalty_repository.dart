import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';

abstract class LoyaltyRepository {
  Future<Either<Failure, int>> getStampCount();
}
