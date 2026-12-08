import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/cafe.dart';
import '../../domain/repositories/food_directory_repository.dart';
import '../datasources/food_local_datasource.dart';
import '../datasources/food_remote_datasource.dart';
import '../models/cafe_hive_model.dart';

class FoodDirectoryRepositoryImpl implements FoodDirectoryRepository {
  const FoodDirectoryRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  final FoodRemoteDataSource remoteDataSource;
  final FoodLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  @override
  Future<Either<Failure, List<Cafe>>> getCafes() async {
    if (await networkInfo.isConnected) {
      try {
        final remoteCafes = await remoteDataSource.getCafes();
        final hiveModels =
            remoteCafes.map(CafeHiveModel.fromModel).toList();
        await localDataSource.cacheCafes(hiveModels);
        return Right(remoteCafes.map((model) => model.toEntity()).toList());
      } on ServerException catch (e) {
        return _fallbackToLocalCache(
          ServerFailure(e.message, e.statusCode),
        );
      } on NetworkException catch (e) {
        return _fallbackToLocalCache(NetworkFailure(e.message));
      } on CacheException catch (e) {
        return Left(CacheFailure(e.message));
      }
    }

    return _getOfflineCafes();
  }

  @override
  Future<Either<Failure, Cafe>> getCafeById(int id) async {
    if (await networkInfo.isConnected) {
      try {
        final remoteCafe = await remoteDataSource.getCafeById(id);
        await localDataSource.cacheCafe(CafeHiveModel.fromModel(remoteCafe));
        return Right(remoteCafe.toEntity());
      } on ServerException catch (e) {
        return _fallbackCafeById(id, ServerFailure(e.message, e.statusCode));
      } on NetworkException catch (e) {
        return _fallbackCafeById(id, NetworkFailure(e.message));
      } on CacheException catch (e) {
        return Left(CacheFailure(e.message));
      }
    }

    return _fallbackCafeById(id, const CacheFailure('Cafe not found offline.'));
  }

  @override
  Future<Either<Failure, List<Cafe>>> searchCafes({
    String? query,
    bool? isVegan,
  }) async {
    final cafesResult = await getCafes();
    return cafesResult.map((cafes) {
      final normalizedQuery = query?.trim().toLowerCase() ?? '';
      return cafes.where((cafe) {
        final matchesQuery = normalizedQuery.isEmpty ||
            cafe.name.toLowerCase().contains(normalizedQuery) ||
            cafe.description.toLowerCase().contains(normalizedQuery) ||
            cafe.address.toLowerCase().contains(normalizedQuery);
        final matchesVegan = isVegan != true || cafe.dietaryBadges.isVegan;
        return matchesQuery && matchesVegan;
      }).toList();
    });
  }

  Future<Either<Failure, List<Cafe>>> _getOfflineCafes() async {
    try {
      final cached = await localDataSource.getCachedCafes();
      if (cached.isEmpty) {
        return const Left(
          CacheFailure('No offline cafes cached yet. Connect once to sync.'),
        );
      }
      return Right(cached.map((model) => model.toEntity()).toList());
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  Future<Either<Failure, List<Cafe>>> _fallbackToLocalCache(
    Failure remoteFailure,
  ) async {
    try {
      final cached = await localDataSource.getCachedCafes();
      if (cached.isNotEmpty) {
        return Right(cached.map((model) => model.toEntity()).toList());
      }
      return Left(remoteFailure);
    } on CacheException {
      return Left(remoteFailure);
    }
  }

  Future<Either<Failure, Cafe>> _fallbackCafeById(
    int id,
    Failure failure,
  ) async {
    try {
      final cached = await localDataSource.getCachedCafeById(id);
      if (cached != null) {
        return Right(cached.toEntity());
      }
      return Left(failure);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }
}
