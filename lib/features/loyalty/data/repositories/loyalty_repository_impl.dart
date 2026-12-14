import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/loyalty_passport.dart';
import '../../domain/repositories/loyalty_repository.dart';
import '../datasources/loyalty_local_datasource.dart';

class LoyaltyRepositoryImpl implements LoyaltyRepository {
  const LoyaltyRepositoryImpl(this._localDataSource);

  final LoyaltyLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, LoyaltyPassport>> getPassport() async {
    try {
      final passport = await _localDataSource.getPassport();
      return Right(passport);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, LoyaltyPassport>> addStamp() async {
    try {
      final current = await _localDataSource.getPassport();
      final nextCount = (current.stampsCount + 1).clamp(0, current.totalSlots);
      final updated = await _localDataSource.savePassport(
        current.copyWith(stampsCount: nextCount),
      );
      return Right(updated);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, LoyaltyPassport>> redeemFreeCoffee() async {
    try {
      final current = await _localDataSource.getPassport();
      if (!current.canRedeemFreeCoffee) {
        return const Left(
          CacheFailure('Collect at least 5 stamps to redeem a free coffee.'),
        );
      }
      final remaining = current.stampsCount - current.freeCoffeeThreshold;
      final updated = await _localDataSource.savePassport(
        current.copyWith(
          stampsCount: remaining,
          redeemedCoffees: current.redeemedCoffees + 1,
        ),
      );
      return Right(updated);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }
}
