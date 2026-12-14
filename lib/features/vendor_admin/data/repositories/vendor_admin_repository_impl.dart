import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/vendor_menu_item.dart';
import '../../domain/repositories/vendor_admin_repository.dart';
import '../datasources/vendor_remote_datasource.dart';
import '../models/vendor_menu_item_model.dart';

class VendorAdminRepositoryImpl implements VendorAdminRepository {
  const VendorAdminRepositoryImpl({
    required this.remoteDataSource,
    required this.networkInfo,
  });

  final VendorRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;

  @override
  Future<Either<Failure, List<VendorMenuItem>>> getMenuItems() async {
    if (!await networkInfo.isConnected) {
      return const Left(
        NetworkFailure('Vendor portal requires an active internet connection.'),
      );
    }
    try {
      final models = await remoteDataSource.getMenuItems();
      return Right(models.map((m) => m.toEntity()).toList());
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, e.statusCode));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, VendorMenuItem>> createMenuItem(
    VendorMenuItem item,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(
        NetworkFailure('Connect to the internet to add menu items.'),
      );
    }
    try {
      final created = await remoteDataSource.createMenuItem(
        VendorMenuItemModel.fromEntity(item),
      );
      return Right(created.toEntity());
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, e.statusCode));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, VendorMenuItem>> updateMenuItem(
    VendorMenuItem item,
  ) async {
    if (!await networkInfo.isConnected) {
      return const Left(
        NetworkFailure('Connect to the internet to update menu items.'),
      );
    }
    try {
      final updated = await remoteDataSource.updateMenuItem(
        VendorMenuItemModel.fromEntity(item),
      );
      return Right(updated.toEntity());
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, e.statusCode));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteMenuItem(int id) async {
    if (!await networkInfo.isConnected) {
      return const Left(
        NetworkFailure('Connect to the internet to delete menu items.'),
      );
    }
    try {
      await remoteDataSource.deleteMenuItem(id);
      return const Right(unit);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, e.statusCode));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    }
  }
}
