import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';

abstract class OrdersRepository {
  Future<Either<Failure, String>> queueOrder({
    required String cafeId,
    required List<String> itemIds,
  });

  Future<Either<Failure, int>> syncPendingOrders();
}
