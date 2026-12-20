@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import 'package:fortbite/core/network/network_info.dart';
import 'package:fortbite/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:fortbite/features/auth/domain/entities/auth_user.dart';
import 'package:fortbite/features/food_directory/data/datasources/food_remote_datasource.dart';
import 'package:fortbite/features/orders/data/datasources/order_local_datasource.dart';
import 'package:fortbite/features/orders/data/datasources/order_remote_datasource.dart';
import 'package:fortbite/features/orders/data/models/order_hive_model.dart';
import 'package:fortbite/features/orders/data/repositories/order_repository_impl.dart';
import 'package:fortbite/features/orders/domain/entities/order.dart';

/// Runs the app's real data layer (Hive + Dio) against a running DEVELOPMENT
/// backend. It creates a throwaway account, so never point it at production:
/// `flutter test test/integration --dart-define=LIVE_API_URL=http://localhost:3000`
const _liveUrl = String.fromEnvironment('LIVE_API_URL');

class _Network implements NetworkInfo {
  bool online = false;
  final _changes = StreamController<bool>.broadcast();

  void reconnect() {
    online = true;
    _changes.add(true);
  }

  @override
  Future<bool> get isConnected async => online;

  @override
  Stream<bool> get onConnectivityChanged => _changes.stream;
}

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late Dio dio;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('fortbite_live_');
    Hive.init(directory.path);
    Hive.registerAdapter(OrderHiveModelAdapter());
    box = await Hive.openBox<dynamic>('pending_orders_box');
    dio = Dio(BaseOptions(baseUrl: _liveUrl));
  });
  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('guest order made offline reaches the server once after sign-in and reconnect', () async {
    final network = _Network();
    var userId = guestUserId;
    final synced = Completer<SyncSummary>();
    final repository = OrderRepositoryImpl(
      localDataSource: OrderLocalDataSourceImpl(box),
      remoteDataSource: OrderRemoteDataSourceImpl(dio),
      networkInfo: network,
      currentUserId: () => userId,
      onAutoSyncCompleted: synced.complete,
    );
    addTearDown(repository.dispose);

    final uuid = const Uuid().v4();
    final created = DateTime.now();
    final placed = await repository.createOrder(
      OrderEntity(
        orderUuid: uuid,
        userId: guestUserId,
        cafeId: 1,
        cafeName: 'Pedlar Street Roasters',
        items: const [
          OrderItemEntity(
            menuItemId: 1,
            name: 'Ceylon Spiced Iced Coffee',
            unitPriceLkr: 1250,
            quantity: 2,
          ),
        ],
        totalAmount: 2500,
        status: OrderStatus.pending,
        isSynced: false,
        createdAt: created,
        tableNumber: '4',
      ),
    );
    expect(placed.getOrElse((f) => throw f).isSynced, isFalse);

    final user = await AuthRemoteDataSourceImpl(dio).register(
      name: 'Live Test',
      email: 'live-$uuid@example.com',
      password: 'secret12',
      role: UserRole.customer,
    );
    dio.options.headers['Authorization'] = 'Bearer ${user.token}';
    userId = user.id;
    expect((await repository.claimGuestOrders(userId)).getOrElse((f) => throw f), 1);

    network.reconnect();
    expect((await synced.future.timeout(const Duration(seconds: 10))).synced, 1);

    final remote = OrderRemoteDataSourceImpl(dio);
    final stored = box.get(uuid) as OrderHiveModel;
    expect(stored.isSynced, isTrue);
    expect((await remote.syncOrders([stored])).single.outcome, SyncOutcome.updated);

    final history = await remote.getOrderHistory();
    expect(history.map((o) => o.orderUuid), [uuid]);
    expect(history.single.totalAmount, 2500);
    expect(history.single.createdAt.difference(created).inSeconds.abs(), lessThan(2));

    expect((await repository.cancelOrder(uuid)).isRight(), isTrue);
    expect((box.get(uuid) as OrderHiveModel).status, 'cancelled');
  }, skip: _liveUrl.isEmpty ? 'set LIVE_API_URL to a development backend' : false);

  test('one deleted menu item does not block the other queued orders', () async {
    final network = _Network();
    final id = const Uuid().v4();
    final user = await AuthRemoteDataSourceImpl(dio).register(
      name: 'Live Batch',
      email: 'live-$id@example.com',
      password: 'secret12',
      role: UserRole.customer,
    );
    dio.options.headers['Authorization'] = 'Bearer ${user.token}';
    final repository = OrderRepositoryImpl(
      localDataSource: OrderLocalDataSourceImpl(box),
      remoteDataSource: OrderRemoteDataSourceImpl(dio),
      networkInfo: network,
      currentUserId: () => user.id,
    );
    addTearDown(repository.dispose);

    Future<String> queue(int menuItemId) async {
      final uuid = const Uuid().v4();
      await repository.createOrder(
        OrderEntity(
          orderUuid: uuid,
          userId: user.id,
          cafeId: 1,
          cafeName: 'Pedlar Street Roasters',
          items: [
            OrderItemEntity(menuItemId: menuItemId, name: 'Item', unitPriceLkr: 100, quantity: 1),
          ],
          totalAmount: 100,
          status: OrderStatus.pending,
          isSynced: false,
          createdAt: DateTime.now(),
        ),
      );
      return uuid;
    }

    final first = await queue(1);
    final stuck = await queue(999999);
    final last = await queue(2);
    network.online = true;

    final summary = (await repository.syncPendingOrders(user.id)).getOrElse((f) => throw f);
    expect((summary.synced, summary.rejected), (2, 1));
    expect((box.get(first) as OrderHiveModel).isSynced, isTrue);
    expect((box.get(last) as OrderHiveModel).isSynced, isTrue);
    expect((box.get(stuck) as OrderHiveModel).isSynced, isFalse);

    // Alone, it still reports the reason, and the customer can cancel it.
    final retry = await repository.syncPendingOrders(user.id);
    expect(retry.getLeft().toNullable()?.message, contains('no longer on this cafe menu'));
    expect((await repository.cancelOrder(stuck)).isRight(), isTrue);
    expect(box.get(stuck), isNull);
  }, skip: _liveUrl.isEmpty ? 'set LIVE_API_URL to a development backend' : false);

  test('cafes and menus parse from the live API', () async {
    final cafes = await FoodRemoteDataSourceImpl(dio).getCafes();
    expect(cafes, hasLength(greaterThanOrEqualTo(3)));
    expect(cafes.first.toEntity().menuItems, isNotEmpty);
  }, skip: _liveUrl.isEmpty ? 'set LIVE_API_URL to a development backend' : false);
}
