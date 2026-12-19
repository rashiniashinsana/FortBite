import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/order.dart';
import '../repositories/order_repository.dart';

class UpdateOrderUseCase {
  const UpdateOrderUseCase(this._repository);

  final OrderRepository _repository;

  Future<Either<Failure, OrderEntity>> call({
    required OrderEntity order,
    required List<OrderItemEntity> items,
    String? tableNumber,
    String? pickupNote,
  }) {
    if (!order.status.isEditable) {
      return Future.value(
        Left(ConflictFailure('The cafe is already ${order.status.label.toLowerCase()} this order.')),
      );
    }
    if (items.isEmpty) {
      return Future.value(const Left(CacheFailure('An order needs at least one item. Cancel it instead.')));
    }
    return _repository.updateOrder(
      orderUuid: order.orderUuid,
      items: items,
      tableNumber: tableNumber,
      pickupNote: pickupNote,
    );
  }
}
