import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/storage/hive_boxes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../orders/domain/entities/order.dart';
import '../../data/datasources/vendor_local_datasource.dart';
import '../../data/datasources/vendor_remote_datasource.dart';
import '../../data/repositories/vendor_admin_repository_impl.dart';
import '../../domain/entities/vendor_menu_item.dart';
import '../../domain/repositories/vendor_admin_repository.dart';

final vendorAdminRepositoryProvider = Provider<VendorAdminRepository>((ref) {
  return VendorAdminRepositoryImpl(
    remoteDataSource: VendorRemoteDataSourceImpl(ref.watch(dioProvider)),
    localDataSource: VendorLocalDataSourceImpl(HiveBoxes.userPreferences),
    networkInfo: ref.watch(networkInfoProvider),
  );
});

class VendorAdminNotifier extends AsyncNotifier<List<VendorMenuItem>> {
  @override
  Future<List<VendorMenuItem>> build() {
    ref.watch(currentUserProvider.select((u) => u.id));
    return _fetch();
  }

  Future<List<VendorMenuItem>> _fetch() async {
    final result = await ref.read(vendorAdminRepositoryProvider).getMenuItems();
    return result.fold((failure) => throw failure, (items) => items);
  }

  Future<void> refresh() async => state = await AsyncValue.guard(_fetch);

  List<VendorMenuItem> get _current => state.value ?? const [];

  Future<String?> saveItem(VendorMenuItem item) async {
    final repo = ref.read(vendorAdminRepositoryProvider);
    final isNew = item.id == 0;
    final result = isNew ? await repo.createMenuItem(item) : await repo.updateMenuItem(item);
    return result.fold((failure) => failure.message, (saved) {
      state = AsyncData(
        isNew ? [saved, ..._current] : [for (final e in _current) e.id == saved.id ? saved : e],
      );
      return null;
    });
  }

  Future<String?> toggleStock(VendorMenuItem item) =>
      saveItem(item.copyWith(isInStock: !item.isInStock));

  Future<String?> deleteItem(int id) async {
    final result = await ref.read(vendorAdminRepositoryProvider).deleteMenuItem(id);
    return result.fold((failure) => failure.message, (_) {
      state = AsyncData(_current.where((e) => e.id != id).toList());
      return null;
    });
  }
}

final vendorAdminProvider = AsyncNotifierProvider<VendorAdminNotifier, List<VendorMenuItem>>(
  VendorAdminNotifier.new,
);

class VendorOrdersNotifier extends AsyncNotifier<List<OrderEntity>> {
  @override
  Future<List<OrderEntity>> build() {
    ref.watch(currentUserProvider.select((u) => u.id));
    return _fetch();
  }

  Future<List<OrderEntity>> _fetch() async {
    final result = await ref.read(vendorAdminRepositoryProvider).getCafeOrders();
    return result.fold((failure) => throw failure, (orders) => orders);
  }

  Future<void> refresh() async => state = await AsyncValue.guard(_fetch);

  Future<String?> advance(OrderEntity order) async {
    final result = await ref.read(vendorAdminRepositoryProvider).advanceOrder(order);
    return result.fold((failure) => failure.message, (updated) {
      state = AsyncData([
        for (final o in state.value ?? const <OrderEntity>[])
          o.orderUuid == updated.orderUuid ? updated : o,
      ]);
      return null;
    });
  }
}

final vendorOrdersProvider = AsyncNotifierProvider<VendorOrdersNotifier, List<OrderEntity>>(
  VendorOrdersNotifier.new,
);
