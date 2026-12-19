import 'package:hive/hive.dart';

import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/order.dart';
import '../models/order_hive_model.dart';

abstract class OrderLocalDataSource {
  Future<void> saveOrder(OrderHiveModel order);
  Future<List<OrderHiveModel>> getOrdersByUser(String userId);
  Future<List<OrderHiveModel>> getUnsyncedOrders(String userId);
  Future<OrderHiveModel?> getOrderByUuid(String orderUuid);
  Future<OrderHiveModel> updateOrder({
    required String orderUuid,
    required List<OrderItemEntity> items,
    String? tableNumber,
    String? pickupNote,
  });
  Future<void> deleteOrder(String orderUuid);
  Future<int> reassignOrders({required String fromUserId, required String toUserId});
}

class OrderLocalDataSourceImpl implements OrderLocalDataSource {
  const OrderLocalDataSourceImpl(this._ordersBox);

  final Box<dynamic> _ordersBox;

  Future<T> _guard<T>(String action, Future<T> Function() body) async {
    try {
      return await body();
    } on CacheException {
      rethrow;
    } catch (e) {
      throw CacheException('Failed to $action: $e');
    }
  }

  Iterable<OrderHiveModel> get _orders => _ordersBox.values.whereType<OrderHiveModel>();

  @override
  Future<void> saveOrder(OrderHiveModel order) =>
      _guard('save offline order', () => _ordersBox.put(order.orderUuid, order));

  @override
  Future<List<OrderHiveModel>> getOrdersByUser(String userId) {
    return _guard('read local orders', () async {
      return _orders.where((o) => o.userId == userId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  @override
  Future<List<OrderHiveModel>> getUnsyncedOrders(String userId) {
    return _guard('read queued orders', () async {
      return _orders.where((o) => o.userId == userId && !o.isSynced).toList();
    });
  }

  @override
  Future<OrderHiveModel?> getOrderByUuid(String orderUuid) {
    return _guard('read order', () async {
      final value = _ordersBox.get(orderUuid);
      return value is OrderHiveModel ? value : null;
    });
  }

  @override
  Future<OrderHiveModel> updateOrder({
    required String orderUuid,
    required List<OrderItemEntity> items,
    String? tableNumber,
    String? pickupNote,
  }) {
    return _guard('update order', () async {
      final existing = _ordersBox.get(orderUuid);
      if (existing is! OrderHiveModel) {
        throw const CacheException('Order not found on this device.');
      }
      final entity = existing.toEntity();
      final updated = OrderHiveModel.fromEntity(
        OrderEntity(
          orderUuid: entity.orderUuid,
          userId: entity.userId,
          cafeId: entity.cafeId,
          cafeName: entity.cafeName,
          items: items,
          totalAmount: items.fold<double>(0, (sum, i) => sum + i.subtotal),
          status: entity.status,
          isSynced: false,
          createdAt: entity.createdAt,
          tableNumber: tableNumber,
          pickupNote: pickupNote,
        ),
      );
      await _ordersBox.put(orderUuid, updated);
      return updated;
    });
  }

  @override
  Future<void> deleteOrder(String orderUuid) =>
      _guard('delete order', () => _ordersBox.delete(orderUuid));

  @override
  Future<int> reassignOrders({required String fromUserId, required String toUserId}) {
    return _guard('claim guest orders', () async {
      final owned = _orders.where((o) => o.userId == fromUserId).toList();
      for (final order in owned) {
        await _ordersBox.put(
          order.orderUuid,
          OrderHiveModel.fromEntity(
            order.toEntity().copyWith(userId: toUserId, isSynced: false),
          ),
        );
      }
      return owned.length;
    });
  }
}
