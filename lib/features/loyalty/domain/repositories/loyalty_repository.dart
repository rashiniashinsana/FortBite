import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/loyalty_passport.dart';

abstract class LoyaltyRepository {
  Future<Either<Failure, LoyaltyPassport>> getPassport();
  Future<Either<Failure, LoyaltyPassport>> addStamp();
  Future<Either<Failure, LoyaltyPassport>> redeemFreeCoffee();
}
