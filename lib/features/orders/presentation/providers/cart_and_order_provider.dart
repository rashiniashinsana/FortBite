import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/network_info.dart';
import '../../../../core/storage/hive_boxes.dart';
import '../../../food_directory/presentation/providers/food_directory_provider.dart';
import '../../data/datasources/order_local_datasource.dart';
import '../../data/datasources/order_remote_datasource.dart';
import '../../data/repositories/order_repository_impl.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/order_repository.dart';
import '../../domain/usecases/cancel_order_usecase.dart';
import '../../domain/usecases/create_order_usecase.dart';
import '../../domain/usecases/get_order_history_usecase.dart';
import '../../domain/usecases/sync_pending_orders_usecase.dart';

const String defaultOrderUserId = 'fortbite_guest_01';

final orderLocalDatasourceProvider = Provider<OrderLocalDataSource>((ref) {
  return OrderLocalDataSourceImpl(HiveBoxes.pendingOrders);
});

final orderRemoteDatasourceProvider = Provider<OrderRemoteDataSource>((ref) {
  return OrderRemoteDataSourceImpl(ref.watch(dioProvider));
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  final repo = OrderRepositoryImpl(
    localDataSource: ref.watch(orderLocalDatasourceProvider),
    remoteDataSource: ref.watch(orderRemoteDatasourceProvider),
    networkInfo: ref.watch(networkInfoProvider),
    onAutoSyncCompleted: (_) {
      ref.invalidate(orderHistoryProvider);
    },
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final createOrderUseCaseProvider = Provider<CreateOrderUseCase>((ref) {
  return CreateOrderUseCase(ref.watch(orderRepositoryProvider));
});

final getOrderHistoryUseCaseProvider = Provider<GetOrderHistoryUseCase>((ref) {
  return GetOrderHistoryUseCase(ref.watch(orderRepositoryProvider));
});

final cancelOrderUseCaseProvider = Provider<CancelOrderUseCase>((ref) {
  return CancelOrderUseCase(ref.watch(orderRepositoryProvider));
});

final syncPendingOrdersUseCaseProvider = Provider<SyncPendingOrdersUseCase>((
  ref,
) {
  return SyncPendingOrdersUseCase(ref.watch(orderRepositoryProvider));
});

class CartState {
  const CartState({this.cafeId, this.cafeName, this.items = const []});

  final int? cafeId;
  final String? cafeName;
  final List<OrderItemEntity> items;

  double get totalAmount =>
      items.fold<double>(0.0, (sum, item) => sum + item.subtotal);

  int get totalItems => items.fold<int>(0, (sum, item) => sum + item.quantity);

  bool get isEmpty => items.isEmpty;

  CartState copyWith({
    int? cafeId,
    String? cafeName,
    List<OrderItemEntity>? items,
  }) {
    return CartState(
      cafeId: cafeId ?? this.cafeId,
      cafeName: cafeName ?? this.cafeName,
      items: items ?? this.items,
    );
  }
}

class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() => const CartState();

  void addItem({
    required int cafeId,
    required String cafeName,
    required OrderItemEntity item,
  }) {
    // Reset cart if switching to a different Galle Fort cafe.
    final currentItems = state.cafeId == null || state.cafeId == cafeId
        ? List<OrderItemEntity>.from(state.items)
        : <OrderItemEntity>[];

    final existingIndex = currentItems.indexWhere(
      (e) => e.menuItemId == item.menuItemId,
    );

    if (existingIndex >= 0) {
      final existing = currentItems[existingIndex];
      currentItems[existingIndex] = existing.copyWith(
        quantity: existing.quantity + item.quantity,
      );
    } else {
      currentItems.add(item);
    }

    state = CartState(cafeId: cafeId, cafeName: cafeName, items: currentItems);
  }

  void updateQuantity(int menuItemId, int quantity) {
    if (quantity <= 0) {
      removeItem(menuItemId);
      return;
    }

    final updated = state.items
        .map(
          (item) => item.menuItemId == menuItemId
              ? item.copyWith(quantity: quantity)
              : item,
        )
        .toList();

    state = state.copyWith(items: updated);
  }

  void removeItem(int menuItemId) {
    final updated = state.items
        .where((item) => item.menuItemId != menuItemId)
        .toList();
    if (updated.isEmpty) {
      state = const CartState();
    } else {
      state = state.copyWith(items: updated);
    }
  }

  void clearCart() {
    state = const CartState();
  }
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(
  CartNotifier.new,
);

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

  @override
  Future<List<OrderEntity>> build() => _fetchHistory();

  Future<List<OrderEntity>> _fetchHistory() async {
    final useCase = ref.read(getOrderHistoryUseCaseProvider);
    final result = await useCase(defaultOrderUserId);
    return result.fold((failure) => throw failure, (orders) => orders);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchHistory);
  }

  Future<OrderEntity?> placeOrder({
    required String tableNumber,
    String? pickupNote,
  }) async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty || cart.cafeId == null || cart.cafeName == null) {
      return null;
    }

    final newOrder = OrderEntity(
      orderUuid: _uuid.v4(),
      userId: defaultOrderUserId,
      cafeId: cart.cafeId!,
      cafeName: cart.cafeName!,
      items: List<OrderItemEntity>.unmodifiable(cart.items),
      totalAmount: cart.totalAmount,
      status: OrderStatus.pending,
      isSynced: false,
      createdAt: DateTime.now(),
      tableNumber: tableNumber.trim(),
      pickupNote: pickupNote != null && pickupNote.trim().isNotEmpty
          ? pickupNote.trim()
          : null,
    );

    final useCase = ref.read(createOrderUseCaseProvider);
    final result = await useCase(newOrder);

    return result.fold(
      (failure) {
        state = AsyncError(failure, StackTrace.current);
        return null;
      },
      (savedOrder) {
        ref.read(cartProvider.notifier).clearCart();
        final current = state.value ?? const <OrderEntity>[];
        state = AsyncData([savedOrder, ...current]);
        return savedOrder;
      },
    );
  }

  Future<String?> cancelOrder(String orderUuid) async {
    final useCase = ref.read(cancelOrderUseCaseProvider);
    final result = await useCase(orderUuid);
    return result.fold((failure) => failure.message, (_) async {
      await refresh();
      return null;
    });
  }

  Future<(int syncedCount, String? error)> syncPendingOrders() async {
    ref.read(isSyncingOrdersProvider.notifier).setSyncing(true);
    try {
      final useCase = ref.read(syncPendingOrdersUseCaseProvider);
      final result = await useCase();
      return await result.fold((failure) async => (0, failure.message), (
        count,
      ) async {
        await refresh();
        return (count, null);
      });
    } finally {
      ref.read(isSyncingOrdersProvider.notifier).setSyncing(false);
    }
  }
}

final orderHistoryProvider =
    AsyncNotifierProvider<OrderHistoryNotifier, List<OrderEntity>>(
      OrderHistoryNotifier.new,
    );
