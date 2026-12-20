import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/storage/hive_boxes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../loyalty/presentation/providers/loyalty_provider.dart';
import '../../data/datasources/order_local_datasource.dart';
import '../../data/datasources/order_remote_datasource.dart';
import '../../data/repositories/order_repository_impl.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/order_repository.dart';
import '../../domain/usecases/cancel_order_usecase.dart';
import '../../domain/usecases/create_order_usecase.dart';
import '../../domain/usecases/get_order_history_usecase.dart';
import '../../domain/usecases/sync_pending_orders_usecase.dart';
import '../../domain/usecases/update_order_usecase.dart';

final orderLocalDatasourceProvider = Provider<OrderLocalDataSource>((ref) {
  return OrderLocalDataSourceImpl(HiveBoxes.pendingOrders);
});

final orderRemoteDatasourceProvider = Provider<OrderRemoteDataSource>((ref) {
  return OrderRemoteDataSourceImpl(ref.watch(dioProvider));
});

/// Latest background auto-sync result, surfaced as a snackbar by the shell.
class AutoSyncEventNotifier extends Notifier<SyncSummary?> {
  @override
  SyncSummary? build() => null;

  void report(SyncSummary summary) => state = summary;
}

final autoSyncEventProvider = NotifierProvider<AutoSyncEventNotifier, SyncSummary?>(
  AutoSyncEventNotifier.new,
);

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  final repo = OrderRepositoryImpl(
    localDataSource: ref.watch(orderLocalDatasourceProvider),
    remoteDataSource: ref.watch(orderRemoteDatasourceProvider),
    networkInfo: ref.watch(networkInfoProvider),
    currentUserId: () => ref.read(currentUserProvider).id,
    onAutoSyncCompleted: (summary) {
      ref.read(autoSyncEventProvider.notifier).report(summary);
      ref.invalidate(orderHistoryProvider);
    },
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final createOrderUseCaseProvider = Provider<CreateOrderUseCase>(
  (ref) => CreateOrderUseCase(ref.watch(orderRepositoryProvider)),
);

final getOrderHistoryUseCaseProvider = Provider<GetOrderHistoryUseCase>(
  (ref) => GetOrderHistoryUseCase(ref.watch(orderRepositoryProvider)),
);

final updateOrderUseCaseProvider = Provider<UpdateOrderUseCase>(
  (ref) => UpdateOrderUseCase(ref.watch(orderRepositoryProvider)),
);

final cancelOrderUseCaseProvider = Provider<CancelOrderUseCase>(
  (ref) => CancelOrderUseCase(ref.watch(orderRepositoryProvider)),
);

final syncPendingOrdersUseCaseProvider = Provider<SyncPendingOrdersUseCase>(
  (ref) => SyncPendingOrdersUseCase(ref.watch(orderRepositoryProvider)),
);

class CartState {
  const CartState({this.cafeId, this.cafeName, this.items = const []});

  final int? cafeId;
  final String? cafeName;
  final List<OrderItemEntity> items;

  double get totalAmount => items.fold<double>(0.0, (sum, item) => sum + item.subtotal);

  int get totalItems => items.fold<int>(0, (sum, item) => sum + item.quantity);

  bool get isEmpty => items.isEmpty;

  int quantityOf(int menuItemId) {
    for (final item in items) {
      if (item.menuItemId == menuItemId) return item.quantity;
    }
    return 0;
  }

  CartState copyWith({List<OrderItemEntity>? items}) {
    return CartState(cafeId: cafeId, cafeName: cafeName, items: items ?? this.items);
  }
}

class CartNotifier extends Notifier<CartState> {
  static const int maxQuantity = 20;

  @override
  CartState build() => const CartState();

  void addItem({
    required int cafeId,
    required String cafeName,
    required OrderItemEntity item,
  }) {
    final currentItems = state.cafeId == null || state.cafeId == cafeId
        ? List<OrderItemEntity>.from(state.items)
        : <OrderItemEntity>[];

    final index = currentItems.indexWhere((e) => e.menuItemId == item.menuItemId);
    if (index >= 0) {
      final existing = currentItems[index];
      currentItems[index] = existing.copyWith(
        quantity: (existing.quantity + item.quantity).clamp(1, maxQuantity),
      );
    } else {
      currentItems.add(item.copyWith(quantity: item.quantity.clamp(1, maxQuantity)));
    }
    state = CartState(cafeId: cafeId, cafeName: cafeName, items: currentItems);
  }

  void updateQuantity(int menuItemId, int quantity) {
    if (quantity <= 0) {
      removeItem(menuItemId);
      return;
    }
    state = state.copyWith(
      items: state.items
          .map(
            (item) => item.menuItemId == menuItemId
                ? item.copyWith(quantity: quantity.clamp(1, maxQuantity))
                : item,
          )
          .toList(),
    );
  }

  void removeItem(int menuItemId) {
    final updated = state.items.where((item) => item.menuItemId != menuItemId).toList();
    state = updated.isEmpty ? const CartState() : state.copyWith(items: updated);
  }

  void clearCart() => state = const CartState();
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(CartNotifier.new);

class IsSyncingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setSyncing(bool value) => state = value;
}

final isSyncingOrdersProvider = NotifierProvider<IsSyncingNotifier, bool>(
  IsSyncingNotifier.new,
);

class OrderHistoryNotifier extends AsyncNotifier<List<OrderEntity>> {
  static const Uuid _uuid = Uuid();

  String get _userId => ref.read(currentUserProvider).id;

  @override
  Future<List<OrderEntity>> build() async {
    final userId = ref.watch(currentUserProvider.select((u) => u.id));
    await ref.read(orderRepositoryProvider).claimGuestOrders(userId);
    return _fetch(userId);
  }

  Future<List<OrderEntity>> _fetch(String userId, {bool localOnly = false}) async {
    final result = await ref.read(getOrderHistoryUseCaseProvider)(userId, localOnly: localOnly);
    return result.fold((failure) => throw failure, (orders) => orders);
  }

  int _latestRefresh = 0;

  Future<void> refresh({bool localOnly = false}) async {
    final current = ++_latestRefresh;
    final orders = await AsyncValue.guard(() => _fetch(_userId, localOnly: localOnly));
    // A slow, older refresh must not replace what a newer one already showed.
    if (ref.mounted && current == _latestRefresh) state = orders;
  }

  /// Shows a change already saved on this phone at once, instead of making the
  /// customer wait for the server (up to a full timeout on a dead connection).
  Future<void> _showLocalThenRefresh() async {
    await refresh(localOnly: true);
    if (ref.mounted) unawaited(refresh());
  }

  /// Returns the saved order, or an error message.
  Future<(OrderEntity?, String?)> placeOrder({
    required String tableNumber,
    String? pickupNote,
  }) async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty || cart.cafeId == null || cart.cafeName == null) {
      return (null, 'Your cart is empty.');
    }

    final note = pickupNote?.trim();
    final newOrder = OrderEntity(
      orderUuid: _uuid.v4(),
      userId: _userId,
      cafeId: cart.cafeId!,
      cafeName: cart.cafeName!,
      items: List<OrderItemEntity>.unmodifiable(cart.items),
      totalAmount: cart.totalAmount,
      status: OrderStatus.pending,
      isSynced: false,
      createdAt: DateTime.now(),
      tableNumber: tableNumber.trim(),
      pickupNote: note == null || note.isEmpty ? null : note,
    );

    final result = await ref.read(createOrderUseCaseProvider)(newOrder);
    return result.fold((failure) => (null, failure.message), (saved) async {
      ref.read(cartProvider.notifier).clearCart();
      await ref.read(loyaltyProvider.notifier).addStamp();
      await _showLocalThenRefresh();
      return (saved, null);
    });
  }

  Future<String?> updateOrder({
    required OrderEntity order,
    required List<OrderItemEntity> items,
    String? tableNumber,
    String? pickupNote,
  }) async {
    final result = await ref.read(updateOrderUseCaseProvider)(
      order: order,
      items: items,
      tableNumber: tableNumber,
      pickupNote: pickupNote,
    );
    await _showLocalThenRefresh();
    return result.fold((failure) => failure.message, (_) => null);
  }

  Future<String?> cancelOrder(String orderUuid) async {
    final result = await ref.read(cancelOrderUseCaseProvider)(orderUuid);
    await _showLocalThenRefresh();
    return result.fold((failure) => failure.message, (_) => null);
  }

  /// Returns a user-facing message and whether it describes an error.
  Future<(String, bool)> syncPendingOrders() async {
    final syncing = ref.read(isSyncingOrdersProvider.notifier)..setSyncing(true);
    try {
      final result = await ref.read(syncPendingOrdersUseCaseProvider)(_userId);
      await refresh();
      return await result.fold(
        (failure) async => (failure.message, true),
        (summary) async => (summary.describe(), summary.rejected > 0),
      );
    } finally {
      syncing.setSyncing(false);
    }
  }
}

final orderHistoryProvider =
    AsyncNotifierProvider<OrderHistoryNotifier, List<OrderEntity>>(OrderHistoryNotifier.new);

final pendingSyncCountProvider = Provider<int>((ref) {
  final orders = ref.watch(orderHistoryProvider).value ?? const [];
  return orders.where((o) => !o.isSynced).length;
});
