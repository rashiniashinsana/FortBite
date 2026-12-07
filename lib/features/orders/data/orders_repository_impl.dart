import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/failures.dart';
import '../domain/orders_repository.dart';

class OrdersRepositoryImpl implements OrdersRepository {
  OrdersRepositoryImpl({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  @override
  Future<Either<Failure, String>> queueOrder({
    required String cafeId,
    required List<String> itemIds,
  }) async {
    final orderId = _uuid.v4();
    return Right(orderId);
  }

  @override
  Future<Either<Failure, int>> syncPendingOrders() async {
    return const Right(0);
  }
}
