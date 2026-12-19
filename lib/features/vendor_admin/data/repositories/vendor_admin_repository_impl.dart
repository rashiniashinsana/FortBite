import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/network/network_info.dart';
import '../../../orders/domain/entities/order.dart';
import '../../domain/entities/vendor_menu_item.dart';
import '../../domain/repositories/vendor_admin_repository.dart';
import '../datasources/vendor_local_datasource.dart';
import '../datasources/vendor_remote_datasource.dart';
import '../models/vendor_menu_item_model.dart';

class VendorAdminRepositoryImpl implements VendorAdminRepository {
  const VendorAdminRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  final VendorRemoteDataSource remoteDataSource;
  final VendorLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  Future<Either<Failure, T>> _online<T>(String offlineMessage, Future<T> Function() call) async {
    if (!await networkInfo.isConnected) return Left(NetworkFailure(offlineMessage));
    try {
      return Right(await call());
    } on AppException catch (e) {
      return Left(failureFromException(e));
    }
  }

  Future<Either<Failure, List<VendorMenuItem>>> _cachedMenu(Failure whenEmpty) async {
    try {
      final cached = await localDataSource.getCachedMenu();
      return cached.isEmpty ? Left(whenEmpty) : Right(cached.map((m) => m.entity).toList());
    } on CacheException {
      return Left(whenEmpty);
    }
  }

  @override
  Future<Either<Failure, List<VendorMenuItem>>> getMenuItems() async {
    if (!await networkInfo.isConnected) {
      return _cachedMenu(
        const NetworkFailure('Offline and no saved copy of your menu yet. Connect once to load it.'),
      );
    }
    try {
      final models = await remoteDataSource.getMenuItems();
      await localDataSource.cacheMenu(models);
      return Right(models.map((m) => m.entity).toList());
    } on UnauthorizedException catch (e) {
      return Left(AuthFailure(e.message));
    } on AppException catch (e) {
      return _cachedMenu(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, VendorMenuItem>> createMenuItem(VendorMenuItem item) {
    return _online('Connect to the internet to add menu items.', () async {
      final created = await remoteDataSource.createMenuItem(VendorMenuItemModel(item));
      return created.entity;
    });
  }

  @override
  Future<Either<Failure, VendorMenuItem>> updateMenuItem(VendorMenuItem item) {
    return _online('Connect to the internet to update menu items.', () async {
      final updated = await remoteDataSource.updateMenuItem(VendorMenuItemModel(item));
      return updated.entity;
    });
  }

  @override
  Future<Either<Failure, Unit>> deleteMenuItem(int id) {
    return _online('Connect to the internet to delete menu items.', () async {
      await remoteDataSource.deleteMenuItem(id);
      return unit;
    });
  }

  @override
  Future<Either<Failure, List<OrderEntity>>> getCafeOrders() {
    return _online('Connect to the internet to see incoming orders.', remoteDataSource.getCafeOrders);
  }

  @override
  Future<Either<Failure, OrderEntity>> advanceOrder(OrderEntity order) {
    final next = order.status.nextVendorStatus;
    if (next == null) {
      return Future.value(Left(ConflictFailure('This order is already ${order.status.label.toLowerCase()}.')));
    }
    return _online(
      'Connect to the internet to update order status.',
      () => remoteDataSource.updateOrderStatus(order.orderUuid, next),
    );
  }
}
