import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/order.dart';
import '../repositories/order_repository.dart';

class GetOrderHistoryUseCase {
  const GetOrderHistoryUseCase(this._repository);

  final OrderRepository _repository;

  Future<Either<Failure, List<OrderEntity>>> call(String userId, {bool localOnly = false}) {
    return _repository.getOrderHistory(userId, localOnly: localOnly);
  }
}
