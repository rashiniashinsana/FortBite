import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:fortbite/core/errors/exceptions.dart';
import 'package:fortbite/core/errors/failures.dart';
import 'package:fortbite/core/network/network_info.dart';
import 'package:fortbite/features/auth/domain/entities/auth_user.dart';
import 'package:fortbite/features/orders/data/datasources/order_local_datasource.dart';
import 'package:fortbite/features/orders/data/datasources/order_remote_datasource.dart';
import 'package:fortbite/features/orders/data/models/order_hive_model.dart';
import 'package:fortbite/features/orders/data/repositories/order_repository_impl.dart';
import 'package:fortbite/features/orders/domain/entities/order.dart';

class FakeNetworkInfo implements NetworkInfo {
  FakeNetworkInfo(this.online);

  bool online;
  final controller = StreamController<bool>.broadcast();

  @override
  Future<bool> get isConnected async => online;

  @override
  Stream<bool> get onConnectivityChanged => controller.stream;
}

class InMemoryOrderLocal implements OrderLocalDataSource {
  final Map<String, OrderHiveModel> store = {};

  @override
  Future<void> saveOrder(OrderHiveModel order) async => store[order.orderUuid] = order;

  @override
  Future<List<OrderHiveModel>> getOrdersByUser(String userId) async =>
      store.values.where((o) => o.userId == userId).toList();

  @override
  Future<List<OrderHiveModel>> getUnsyncedOrders(String userId) async =>
      store.values.where((o) => o.userId == userId && !o.isSynced).toList();

  @override
  Future<OrderHiveModel?> getOrderByUuid(String orderUuid) async => store[orderUuid];

  @override
  Future<OrderHiveModel> updateOrder({
    required String orderUuid,
    required List<OrderItemEntity> items,
    String? tableNumber,
    String? pickupNote,
  }) async {
    final updated = OrderHiveModel.fromEntity(
      store[orderUuid]!.toEntity().copyWith(
        items: items,
        totalAmount: items.fold<double>(0, (s, i) => s + i.subtotal),
        tableNumber: tableNumber,
        isSynced: false,
      ),
    );
    store[orderUuid] = updated;
    return updated;
  }

  @override
  Future<void> deleteOrder(String orderUuid) async => store.remove(orderUuid);

  @override
  Future<int> reassignOrders({required String fromUserId, required String toUserId}) async {
    final owned = store.values.where((o) => o.userId == fromUserId).toList();
    for (final o in owned) {
      store[o.orderUuid] = OrderHiveModel.fromEntity(o.toEntity().copyWith(userId: toUserId));
    }
    return owned.length;
  }
}

class ScriptedOrderRemote implements OrderRemoteDataSource {
  SyncOutcome outcome = SyncOutcome.created;
  final Set<String> rejectedUuids = {};
  OrderStatus serverStatus = OrderStatus.pending;
  bool throwNetworkError = false;
  final List<List<OrderHiveModel>> pushes = [];

  @override
  Future<List<OrderSyncResult>> syncOrders(List<OrderHiveModel> orders) async {
    if (throwNetworkError) throw const NetworkException();
    pushes.add(orders);
    return [
      for (final o in orders)
        if (rejectedUuids.contains(o.orderUuid))
          OrderSyncResult(orderUuid: o.orderUuid, outcome: SyncOutcome.rejected)
        else
          OrderSyncResult(
            orderUuid: o.orderUuid,
            outcome: outcome,
            serverCopy: OrderHiveModel.fromEntity(
              o.toEntity().copyWith(isSynced: true, status: serverStatus),
            ),
          ),
    ];
  }

  @override
  Future<List<OrderHiveModel>> getOrderHistory() async => const [];
}

OrderEntity _order({String uuid = 'o-1', String userId = '7'}) => OrderEntity(
  orderUuid: uuid,
  userId: userId,
  cafeId: 1,
  cafeName: 'Pedlar Street Roasters',
  items: const [
    OrderItemEntity(menuItemId: 1, name: 'Spiced Latte', unitPriceLkr: 1250, quantity: 2),
  ],
  totalAmount: 2500,
  status: OrderStatus.pending,
  isSynced: false,
  createdAt: DateTime(2026, 12, 19, 10),
  tableNumber: 'Verandah 4',
);

void main() {
  late InMemoryOrderLocal local;
  late ScriptedOrderRemote remote;
  late FakeNetworkInfo network;
  late OrderRepositoryImpl repo;
  var currentUser = '7';

  setUp(() {
    local = InMemoryOrderLocal();
    remote = ScriptedOrderRemote();
    network = FakeNetworkInfo(true);
    currentUser = '7';
    repo = OrderRepositoryImpl(
      localDataSource: local,
      remoteDataSource: remote,
      networkInfo: network,
      currentUserId: () => currentUser,
    );
  });

  tearDown(() => repo.dispose());

  test('offline order is queued locally and not pushed', () async {
    network.online = false;
    final result = await repo.createOrder(_order());

    expect(result.isRight(), isTrue);
    expect(local.store['o-1']!.isSynced, isFalse);
    expect(remote.pushes, isEmpty);
  });

  test('online order is pushed and stored as the synced server copy', () async {
    await repo.createOrder(_order());

    expect(remote.pushes, hasLength(1));
    expect(local.store['o-1']!.isSynced, isTrue);
  });

  test('network failure mid-push keeps the order queued', () async {
    remote.throwNetworkError = true;
    final result = await repo.createOrder(_order());

    expect(result.isRight(), isTrue);
    expect(local.store['o-1']!.isSynced, isFalse);
  });

  test('reconnecting auto-syncs the queue', () async {
    network.online = false;
    await repo.createOrder(_order());

    network.online = true;
    network.controller.add(true);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(local.store['o-1']!.isSynced, isTrue);
  });

  test('a rejected order stays queued while the rest of the batch syncs', () async {
    network.online = false;
    await repo.createOrder(_order());
    await repo.createOrder(_order(uuid: 'bad'));
    await repo.createOrder(_order(uuid: 'o-2'));
    network.online = true;
    remote.rejectedUuids.add('bad');

    final summary = (await repo.syncPendingOrders('7')).getRight().toNullable()!;

    expect((summary.synced, summary.rejected), (2, 1));
    expect(local.store['o-1']!.isSynced, isTrue);
    expect(local.store['o-2']!.isSynced, isTrue);
    expect(local.store['bad']!.isSynced, isFalse);
  });

  test('edit conflict keeps the cafe version and reports it', () async {
    network.online = false;
    await repo.createOrder(_order());
    network.online = true;
    remote
      ..outcome = SyncOutcome.conflict
      ..serverStatus = OrderStatus.preparing;

    final result = await repo.updateOrder(
      orderUuid: 'o-1',
      items: const [OrderItemEntity(menuItemId: 1, name: 'Spiced Latte', unitPriceLkr: 1250, quantity: 5)],
      tableNumber: 'Verandah 4',
    );

    expect(result.getLeft().toNullable(), isA<ConflictFailure>());
    expect(local.store['o-1']!.status, OrderStatus.preparing.name);
    expect(local.store['o-1']!.isSynced, isTrue);
  });

  test('offline cancellation of a synced order is queued for later', () async {
    await repo.createOrder(_order());
    network.online = false;

    final result = await repo.cancelOrder('o-1');

    expect(result.isRight(), isTrue);
    expect(local.store['o-1']!.status, OrderStatus.cancelled.name);
    expect(local.store['o-1']!.isSynced, isFalse);
  });

  test('guest orders never reach the server until claimed by an account', () async {
    currentUser = guestUserId;
    await repo.createOrder(_order(userId: guestUserId));
    final sync = await repo.syncPendingOrders(guestUserId);

    expect(sync.getLeft().toNullable(), isA<AuthFailure>());
    expect(remote.pushes, isEmpty);

    final claimed = await repo.claimGuestOrders('7');
    expect(claimed.getRight().toNullable(), 1);
    final summary = await repo.syncPendingOrders('7');
    expect(summary.getRight().toNullable()?.synced, 1);
  });
}
