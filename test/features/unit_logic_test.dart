import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fortbite/core/errors/exceptions.dart';
import 'package:fortbite/core/utils/validators.dart';
import 'package:fortbite/core/widgets/quantity_stepper.dart';
import 'package:fortbite/features/loyalty/data/datasources/loyalty_local_datasource.dart';
import 'package:fortbite/features/loyalty/data/repositories/loyalty_repository_impl.dart';
import 'package:fortbite/features/loyalty/domain/entities/loyalty_passport.dart';
import 'package:fortbite/features/orders/data/models/order_hive_model.dart';
import 'package:fortbite/features/orders/domain/entities/order.dart';
import 'package:fortbite/features/orders/presentation/providers/cart_and_order_provider.dart';

class _MemoryLoyalty implements LoyaltyLocalDataSource {
  LoyaltyPassport passport = const LoyaltyPassport(stampsCount: 0);

  @override
  Future<LoyaltyPassport> getPassport() async => passport;

  @override
  Future<LoyaltyPassport> savePassport(LoyaltyPassport value) async {
    passport = value;
    return value;
  }
}

class _BrokenLoyalty implements LoyaltyLocalDataSource {
  @override
  Future<LoyaltyPassport> getPassport() => throw const CacheException();

  @override
  Future<LoyaltyPassport> savePassport(LoyaltyPassport passport) => throw const CacheException();
}

const _latte = OrderItemEntity(menuItemId: 1, name: 'Latte', unitPriceLkr: 950, quantity: 1);
const _cookie = OrderItemEntity(menuItemId: 2, name: 'Cookie', unitPriceLkr: 400, quantity: 2);

void main() {
  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('nimali@'), isNotNull);
      expect(Validators.email(' nimali@fortbite.lk '), isNull);
    });

    test('price', () {
      expect(Validators.priceLkr('abc'), isNotNull);
      expect(Validators.priceLkr('0'), isNotNull);
      expect(Validators.priceLkr('1,250'), isNull);
    });

    test('server url', () {
      expect(Validators.serverUrl('192.168.1.2:3000'), isNotNull);
      expect(Validators.serverUrl('http://192.168.1.2:3000'), isNull);
      expect(Validators.serverUrl('http://192.168.1.2:3000', httpsOnly: true), isNotNull);
      expect(Validators.serverUrl('https://api.example.com', httpsOnly: true), isNull);
    });

    test('formatLkr groups thousands', () {
      expect(formatLkr(1250), 'LKR 1,250');
      expect(formatLkr(950), 'LKR 950');
    });
  });

  group('CartNotifier', () {
    late ProviderContainer container;

    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    test('adds, merges and totals items', () {
      final cart = container.read(cartProvider.notifier)
        ..addItem(cafeId: 1, cafeName: 'Roasters', item: _latte)
        ..addItem(cafeId: 1, cafeName: 'Roasters', item: _latte)
        ..addItem(cafeId: 1, cafeName: 'Roasters', item: _cookie);
      expect(cart.state.quantityOf(1), 2);
      expect(cart.state.totalItems, 4);
      expect(cart.state.totalAmount, 2700);
    });

    test('switching cafe starts a fresh cart', () {
      final cart = container.read(cartProvider.notifier)
        ..addItem(cafeId: 1, cafeName: 'Roasters', item: _latte)
        ..addItem(cafeId: 2, cafeName: 'Courtyard', item: _cookie);
      expect(cart.state.cafeId, 2);
      expect(cart.state.items, hasLength(1));
    });

    test('quantity zero removes the line and empties the cart', () {
      final cart = container.read(cartProvider.notifier)
        ..addItem(cafeId: 1, cafeName: 'Roasters', item: _latte)
        ..updateQuantity(1, 0);
      expect(cart.state.isEmpty, isTrue);
      expect(cart.state.cafeId, isNull);
    });
  });

  group('LoyaltyRepository', () {
    test('redeem needs five stamps and keeps the remainder', () async {
      final store = _MemoryLoyalty();
      final repo = LoyaltyRepositoryImpl(store);

      expect((await repo.redeemFreeCoffee()).isLeft(), isTrue);
      for (var i = 0; i < 6; i++) {
        await repo.addStamp();
      }
      final redeemed = await repo.redeemFreeCoffee();
      expect(redeemed.getRight().toNullable()?.stampsCount, 1);
      expect(store.passport.redeemedCoffees, 1);
    });

    test('cache errors become failures', () async {
      final result = await LoyaltyRepositoryImpl(_BrokenLoyalty()).getPassport();
      expect(result.isLeft(), isTrue);
    });
  });

  testWidgets('QuantityStepper shows Add at zero and steps within bounds', (tester) async {
    var quantity = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => QuantityStepper(
              quantity: quantity,
              max: 2,
              onChanged: (q) => setState(() => quantity = q),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Add'));
    await tester.pump();
    expect(quantity, 1);

    await tester.tap(find.byTooltip('Increase'));
    await tester.pump();
    await tester.tap(find.byTooltip('Increase'));
    await tester.pump();
    expect(quantity, 2);

    await tester.tap(find.byTooltip('Decrease'));
    await tester.pump();
    expect(quantity, 1);
  });

  test('order times are sent in UTC and survive the round trip', () {
    final created = DateTime(2026, 12, 20, 10, 30);
    final json = OrderHiveModel.fromEntity(
      OrderEntity(
        orderUuid: '3f2b8c1e-9a4d-4e6b-8f0a-1c2d3e4f5a6b',
        userId: '7',
        cafeId: 1,
        cafeName: 'Pedlar Street Roasters',
        items: const [],
        totalAmount: 0,
        status: OrderStatus.pending,
        isSynced: false,
        createdAt: created,
      ),
    ).toJson();

    expect(json['created_at'], endsWith('Z'));
    expect(OrderHiveModel.fromJson(json).createdAt.toLocal(), created);
  });
}
