import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/network_info.dart';
import '../../../food_directory/presentation/providers/food_directory_provider.dart';
import '../../data/datasources/vendor_remote_datasource.dart';
import '../../data/repositories/vendor_admin_repository_impl.dart';
import '../../domain/entities/vendor_menu_item.dart';
import '../../domain/repositories/vendor_admin_repository.dart';

final vendorRemoteDatasourceProvider = Provider<VendorRemoteDataSource>((ref) {
  return VendorRemoteDataSourceImpl(ref.watch(dioProvider));
});

final vendorAdminRepositoryProvider = Provider<VendorAdminRepository>((ref) {
  return VendorAdminRepositoryImpl(
    remoteDataSource: ref.watch(vendorRemoteDatasourceProvider),
    networkInfo: ref.watch(networkInfoProvider),
  );
});

class VendorAdminNotifier extends AsyncNotifier<List<VendorMenuItem>> {
  @override
  Future<List<VendorMenuItem>> build() => _fetchMenuItems();

  Future<List<VendorMenuItem>> _fetchMenuItems() async {
    final result = await ref.read(vendorAdminRepositoryProvider).getMenuItems();
    return result.fold((failure) => throw failure, (items) => items);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchMenuItems);
  }

  Future<String?> createItem(VendorMenuItem item) async {
    final result = await ref
        .read(vendorAdminRepositoryProvider)
        .createMenuItem(item);
    return result.fold((failure) => failure.message, (created) {
      final current = state.value ?? const <VendorMenuItem>[];
      state = AsyncData([created, ...current]);
      return null;
    });
  }

  Future<String?> updateItem(VendorMenuItem item) async {
    final result = await ref
        .read(vendorAdminRepositoryProvider)
        .updateMenuItem(item);
    return result.fold((failure) => failure.message, (updated) {
      final current = state.value ?? const <VendorMenuItem>[];
      state = AsyncData(
        current.map((e) => e.id == updated.id ? updated : e).toList(),
      );
      return null;
    });
  }

  Future<String?> toggleStock(VendorMenuItem item) {
    return updateItem(item.copyWith(isInStock: !item.isInStock));
  }

  Future<String?> deleteItem(int id) async {
    final result = await ref
        .read(vendorAdminRepositoryProvider)
        .deleteMenuItem(id);
    return result.fold((failure) => failure.message, (_) {
      final current = state.value ?? const <VendorMenuItem>[];
      state = AsyncData(current.where((e) => e.id != id).toList());
      return null;
    });
  }
}

final vendorAdminProvider =
    AsyncNotifierProvider<VendorAdminNotifier, List<VendorMenuItem>>(
      VendorAdminNotifier.new,
    );
