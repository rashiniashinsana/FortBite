import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/order.dart';

abstract class OrderRepository {
  Future<Either<Failure, OrderEntity>> createOrder(OrderEntity order);

  Future<Either<Failure, List<OrderEntity>>> getOrderHistory(String userId);

  Future<Either<Failure, OrderEntity>> updateOrderItems({
    required String orderUuid,
    required List<OrderItemEntity> items,
  });

  Future<Either<Failure, Unit>> cancelOrder(String orderUuid);

  Future<Either<Failure, int>> syncPendingOrders();
}
