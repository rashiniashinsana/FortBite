import 'dart:async';

import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/network/network_info.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/order_repository.dart';
import '../datasources/order_local_datasource.dart';
import '../datasources/order_remote_datasource.dart';
import '../models/order_hive_model.dart';

/// Offline-first order store. Every write lands in Hive first; the queue is
/// pushed to `/orders/sync` when online, and the server copy is authoritative
/// once a cafe has started preparing an order (server-wins conflict policy).
class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.networkInfo,
    required this.currentUserId,
    this.onAutoSyncCompleted,
  }) {
    _connectivitySubscription = networkInfo.onConnectivityChanged.listen((online) {
      if (online) unawaited(_autoSync());
    });
  }

  final OrderLocalDataSource localDataSource;
  final OrderRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;
  final String Function() currentUserId;
  final void Function(SyncSummary summary)? onAutoSyncCompleted;
  StreamSubscription<bool>? _connectivitySubscription;

  void dispose() => unawaited(_connectivitySubscription?.cancel());

  bool _canReachServer(String userId) => userId != guestUserId;

  Future<void> _autoSync() async {
    final result = await syncPendingOrders(currentUserId());
    result.fold((_) {}, (summary) {
      if (!summary.isEmpty) onAutoSyncCompleted?.call(summary);
    });
  }

  Future<SyncSummary> _pushAndApply(List<OrderHiveModel> orders) async {
    final results = await remoteDataSource.syncOrders(orders);
    var synced = 0, conflicts = 0, rejected = 0;
    for (final result in results) {
      switch (result.outcome) {
        case SyncOutcome.discarded:
          await localDataSource.deleteOrder(result.orderUuid);
          synced++;
        case SyncOutcome.rejected:
          rejected++;
        case SyncOutcome.conflict:
          conflicts++;
          if (result.serverCopy != null) await localDataSource.saveOrder(result.serverCopy!);
        case SyncOutcome.created || SyncOutcome.updated || SyncOutcome.cancelled:
          synced++;
          if (result.serverCopy != null) await localDataSource.saveOrder(result.serverCopy!);
      }
    }
    return SyncSummary(synced: synced, conflicts: conflicts, rejected: rejected);
  }

  /// Pushes one locally-changed order if possible. Offline/server errors keep it queued.
  Future<Either<Failure, OrderEntity>> _pushSingle(OrderHiveModel local) async {
    if (!_canReachServer(local.userId) || !await networkInfo.isConnected) {
      return Right(local.toEntity());
    }
    try {
      final summary = await _pushAndApply([local]);
      final stored = await localDataSource.getOrderByUuid(local.orderUuid);
      if (summary.conflicts > 0) {
        return Left(
          ConflictFailure(
            'The cafe already started this order, so their version was kept.',
          ),
        );
      }
      return Right((stored ?? local).toEntity());
    } on AppException {
      return Right(local.toEntity());
    }
  }

  @override
  Future<Either<Failure, OrderEntity>> createOrder(OrderEntity order) async {
    try {
      final local = OrderHiveModel.fromEntity(order.copyWith(isSynced: false));
      await localDataSource.saveOrder(local);
      return await _pushSingle(local);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, List<OrderEntity>>> getOrderHistory(String userId) async {
    try {
      final localOrders = await localDataSource.getOrdersByUser(userId);
      List<OrderEntity> localOnly() => localOrders.map((m) => m.toEntity()).toList();

      if (!_canReachServer(userId) || !await networkInfo.isConnected) {
        return Right(localOnly());
      }

      try {
        final remoteOrders = await remoteDataSource.getOrderHistory();
        final queued = {for (final o in localOrders.where((o) => !o.isSynced)) o.orderUuid: o};
        for (final order in remoteOrders) {
          if (!queued.containsKey(order.orderUuid)) await localDataSource.saveOrder(order);
        }
        final merged = <String, OrderHiveModel>{
          for (final order in remoteOrders) order.orderUuid: order,
          ...queued,
        };
        return Right(
          merged.values.map((m) => m.toEntity()).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
      } on AppException {
        return Right(localOnly());
      }
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, OrderEntity>> updateOrder({
    required String orderUuid,
    required List<OrderItemEntity> items,
    String? tableNumber,
    String? pickupNote,
  }) async {
    try {
      final updated = await localDataSource.updateOrder(
        orderUuid: orderUuid,
        items: items,
        tableNumber: tableNumber,
        pickupNote: pickupNote,
      );
      return await _pushSingle(updated);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Unit>> cancelOrder(String orderUuid) async {
    try {
      final existing = await localDataSource.getOrderByUuid(orderUuid);
      if (existing == null) return const Right(unit);
      final entity = existing.toEntity();
      if (!entity.status.isEditable) {
        return Left(ConflictFailure('This order is already ${entity.status.label.toLowerCase()}.'));
      }
      if (!_canReachServer(existing.userId)) {
        await localDataSource.deleteOrder(orderUuid);
        return const Right(unit);
      }

      final cancelled = OrderHiveModel.fromEntity(
        entity.copyWith(status: OrderStatus.cancelled, isSynced: false),
      );
      await localDataSource.saveOrder(cancelled);
      return (await _pushSingle(cancelled)).map((_) => unit);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, SyncSummary>> syncPendingOrders(String userId) async {
    if (!_canReachServer(userId)) {
      return const Left(
        AuthFailure('Guest orders stay on this phone. Sign in to send them to the cafe.'),
      );
    }
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('Still offline. Queued orders will sync when online.'));
    }
    try {
      final pending = await localDataSource.getUnsyncedOrders(userId);
      if (pending.isEmpty) return const Right(SyncSummary());
      return Right(await _pushAndApply(pending));
    } on AppException catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, int>> claimGuestOrders(String userId) async {
    if (!_canReachServer(userId)) return const Right(0);
    try {
      return Right(
        await localDataSource.reassignOrders(fromUserId: guestUserId, toUserId: userId),
      );
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }
}
