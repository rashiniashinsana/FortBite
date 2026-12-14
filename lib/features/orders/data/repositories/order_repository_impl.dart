import 'dart:async';

import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/order_repository.dart';
import '../datasources/order_local_datasource.dart';
import '../datasources/order_remote_datasource.dart';
import '../models/order_hive_model.dart';

class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.networkInfo,
    this.onAutoSyncCompleted,
  }) {
    _connectivitySubscription = networkInfo.onConnectivityChanged.listen((
      isConnected,
    ) {
      if (isConnected) {
        unawaited(_handleReconnect());
      }
    });
  }

  final OrderLocalDataSource localDataSource;
  final OrderRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;
  final void Function(int syncedCount)? onAutoSyncCompleted;
  StreamSubscription<bool>? _connectivitySubscription;

  Future<void> _handleReconnect() async {
    final result = await syncPendingOrders();
    result.fold((_) {}, (count) {
      if (count > 0) {
        onAutoSyncCompleted?.call(count);
      }
    });
  }

  void dispose() {
    unawaited(_connectivitySubscription?.cancel());
  }

  @override
  Future<Either<Failure, OrderEntity>> createOrder(OrderEntity order) async {
    try {
      final localModel = OrderHiveModel.fromEntity(
        order.copyWith(isSynced: false),
      );
      await localDataSource.saveOrder(localModel);

      if (await networkInfo.isConnected) {
        try {
          await remoteDataSource.syncOrders([localModel]);
          await localDataSource.markAsSynced(order.orderUuid);
          return Right(order.copyWith(isSynced: true));
        } on AppException {
          // Keep queued locally if remote sync fails mid-flight.
          return Right(order.copyWith(isSynced: false));
        }
      }

      return Right(order.copyWith(isSynced: false));
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, List<OrderEntity>>> getOrderHistory(
    String userId,
  ) async {
    try {
      final localOrders = await localDataSource.getOrdersByUser(userId);
      if (await networkInfo.isConnected) {
        try {
          final remoteOrders = await remoteDataSource.getOrderHistory(userId);
          final unsyncedLocal = localOrders.where((o) => !o.isSynced).toList();
          final merged = <String, OrderHiveModel>{
            for (final order in remoteOrders) order.orderUuid: order,
            for (final order in unsyncedLocal) order.orderUuid: order,
          };
          for (final order in remoteOrders) {
            if (!merged[order.orderUuid]!.isSynced) continue;
            await localDataSource.saveOrder(order);
          }
          final result = merged.values.map((m) => m.toEntity()).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return Right(result);
        } on AppException {
          return Right(localOrders.map((m) => m.toEntity()).toList());
        }
      }

      return Right(localOrders.map((m) => m.toEntity()).toList());
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, OrderEntity>> updateOrderItems({
    required String orderUuid,
    required List<OrderItemEntity> items,
  }) async {
    try {
      final updated = await localDataSource.updateOrderItems(
        orderUuid: orderUuid,
        items: items,
      );
      if (await networkInfo.isConnected) {
        try {
          await remoteDataSource.syncOrders([updated]);
          await localDataSource.markAsSynced(orderUuid);
          return Right(updated.toEntity().copyWith(isSynced: true));
        } on AppException {
          return Right(updated.toEntity());
        }
      }
      return Right(updated.toEntity());
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Unit>> cancelOrder(String orderUuid) async {
    try {
      final existing = await localDataSource.getOrderByUuid(orderUuid);
      if (existing != null && existing.isSynced) {
        if (!await networkInfo.isConnected) {
          return const Left(
            NetworkFailure(
              'Connect to the internet to cancel an already-synced order.',
            ),
          );
        }
        try {
          await remoteDataSource.cancelOrder(orderUuid);
        } on ServerException catch (e) {
          return Left(ServerFailure(e.message, e.statusCode));
        } on NetworkException catch (e) {
          return Left(NetworkFailure(e.message));
        }
      }

      await localDataSource.cancelOrder(orderUuid);
      return const Right(unit);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, int>> syncPendingOrders() async {
    if (!await networkInfo.isConnected) {
      return const Left(
        NetworkFailure('Still offline. Queued orders will sync when online.'),
      );
    }

    try {
      final pending = await localDataSource.getUnsyncedOrders();
      if (pending.isEmpty) return const Right(0);

      await remoteDataSource.syncOrders(pending);
      for (final order in pending) {
        await localDataSource.markAsSynced(order.orderUuid);
      }
      return Right(pending.length);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, e.statusCode));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }
}
