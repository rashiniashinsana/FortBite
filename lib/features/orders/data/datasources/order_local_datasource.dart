import 'package:hive/hive.dart';

import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/order.dart';
import '../models/order_hive_model.dart';

abstract class OrderLocalDataSource {
  Future<void> saveOrder(OrderHiveModel order);
  Future<List<OrderHiveModel>> getOrdersByUser(String userId);
  Future<List<OrderHiveModel>> getUnsyncedOrders();
  Future<OrderHiveModel?> getOrderByUuid(String orderUuid);
  Future<OrderHiveModel> updateOrderItems({
    required String orderUuid,
    required List<OrderItemEntity> items,
  });
  Future<void> markAsSynced(String orderUuid);
  Future<void> cancelOrder(String orderUuid);
}

class OrderLocalDataSourceImpl implements OrderLocalDataSource {
  const OrderLocalDataSourceImpl(this._ordersBox);

  final Box<dynamic> _ordersBox;

  @override
  Future<void> saveOrder(OrderHiveModel order) async {
    try {
      await _ordersBox.put(order.orderUuid, order);
    } catch (e) {
      throw CacheException('Failed to save offline order: $e');
    }
  }

  @override
  Future<List<OrderHiveModel>> getOrdersByUser(String userId) async {
    try {
      final orders =
          _ordersBox.values
              .whereType<OrderHiveModel>()
              .where((order) => order.userId == userId)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    } catch (e) {
      throw CacheException('Failed to read local orders: $e');
    }
  }

  @override
  Future<List<OrderHiveModel>> getUnsyncedOrders() async {
    try {
      return _ordersBox.values
          .whereType<OrderHiveModel>()
          .where(
            (order) =>
                !order.isSynced && order.status != OrderStatus.cancelled.name,
          )
          .toList();
    } catch (e) {
      throw CacheException('Failed to fetch unsynced orders: $e');
    }
  }

  @override
  Future<OrderHiveModel?> getOrderByUuid(String orderUuid) async {
    try {
      final value = _ordersBox.get(orderUuid);
      return value is OrderHiveModel ? value : null;
    } catch (e) {
      throw CacheException('Failed to read order $orderUuid: $e');
    }
  }

  @override
  Future<OrderHiveModel> updateOrderItems({
    required String orderUuid,
    required List<OrderItemEntity> items,
  }) async {
    try {
      final existing = _ordersBox.get(orderUuid);
      if (existing is! OrderHiveModel) {
        throw const CacheException('Order not found in local cache.');
      }
      final updatedTotal = items.fold<double>(
        0.0,
        (sum, item) => sum + item.subtotal,
      );
      final updatedEntity = existing.toEntity().copyWith(
        items: items,
        totalAmount: updatedTotal,
        isSynced: false,
      );
      final updatedModel = OrderHiveModel.fromEntity(updatedEntity);
      await _ordersBox.put(orderUuid, updatedModel);
      return updatedModel;
    } catch (e) {
      if (e is CacheException) rethrow;
      throw CacheException('Failed to update order items: $e');
    }
  }

  @override
  Future<void> markAsSynced(String orderUuid) async {
    try {
      final existing = _ordersBox.get(orderUuid);
      if (existing is OrderHiveModel) {
        final synced = OrderHiveModel.fromEntity(
          existing.toEntity().copyWith(isSynced: true),
        );
        await _ordersBox.put(orderUuid, synced);
      }
    } catch (e) {
      throw CacheException('Failed to mark order as synced: $e');
    }
  }

  @override
  Future<void> cancelOrder(String orderUuid) async {
    try {
      final existing = _ordersBox.get(orderUuid);
      if (existing is! OrderHiveModel) return;

      if (!existing.isSynced) {
        await _ordersBox.delete(orderUuid);
      } else {
        final cancelled = OrderHiveModel.fromEntity(
          existing.toEntity().copyWith(status: OrderStatus.cancelled),
        );
        await _ordersBox.put(orderUuid, cancelled);
      }
    } catch (e) {
      throw CacheException('Failed to cancel local order: $e');
    }
  }
}
