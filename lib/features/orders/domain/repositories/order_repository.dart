import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/order.dart';

abstract class OrderRepository {
  /// Saves locally first (offline-first), then pushes when online.
  Future<Either<Failure, OrderEntity>> createOrder(OrderEntity order);

  /// With [localOnly], returns this phone's copy without waiting for the server.
  Future<Either<Failure, List<OrderEntity>>> getOrderHistory(
    String userId, {
    bool localOnly = false,
  });

  Future<Either<Failure, OrderEntity>> updateOrder({
    required String orderUuid,
    required List<OrderItemEntity> items,
    String? tableNumber,
    String? pickupNote,
  });

  Future<Either<Failure, Unit>> cancelOrder(String orderUuid);

  Future<Either<Failure, SyncSummary>> syncPendingOrders(String userId);

  /// Moves orders queued in guest mode to the account that just signed in.
  Future<Either<Failure, int>> claimGuestOrders(String userId);

  /// Sends whatever was already queued when a customer's session opens, as no
  /// connectivity change will announce it. Reports like any background sync.
  Future<void> syncOnSessionStart(String userId);
}
