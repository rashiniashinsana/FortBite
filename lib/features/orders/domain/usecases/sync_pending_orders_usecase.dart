import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/order.dart';
import '../repositories/order_repository.dart';

class SyncPendingOrdersUseCase {
  const SyncPendingOrdersUseCase(this._repository);

  final OrderRepository _repository;

  Future<Either<Failure, SyncSummary>> call(String userId) {
    return _repository.syncPendingOrders(userId);
  }
}
