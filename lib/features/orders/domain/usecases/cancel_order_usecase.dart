import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/order_repository.dart';

class CancelOrderUseCase {
  const CancelOrderUseCase(this._repository);

  final OrderRepository _repository;

  Future<Either<Failure, Unit>> call(String orderUuid) {
    return _repository.cancelOrder(orderUuid);
  }
}
