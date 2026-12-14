import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/order_repository.dart';

class SyncPendingOrdersUseCase {
  const SyncPendingOrdersUseCase(this._repository);

  final OrderRepository _repository;

  Future<Either<Failure, int>> call() {
    return _repository.syncPendingOrders();
  }
}
