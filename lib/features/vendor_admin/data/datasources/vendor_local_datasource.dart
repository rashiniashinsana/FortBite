import 'dart:convert';

import 'package:hive/hive.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/storage/hive_boxes.dart';
import '../models/vendor_menu_item_model.dart';

/// Read-only offline copy of the vendor's menu (writes always need the server).
abstract class VendorLocalDataSource {
  Future<List<VendorMenuItemModel>> getCachedMenu();
  Future<void> cacheMenu(List<VendorMenuItemModel> items);
  Future<void> clear();
}

class VendorLocalDataSourceImpl implements VendorLocalDataSource {
  const VendorLocalDataSourceImpl(this._prefsBox);

  final Box<dynamic> _prefsBox;

  @override
  Future<List<VendorMenuItemModel>> getCachedMenu() async {
    try {
      final raw = _prefsBox.get(HiveBoxes.vendorMenuCacheKey);
      if (raw is! String) return const [];
      final decoded = jsonDecode(raw);
      return decoded is List
          ? decoded.whereType<Map<String, dynamic>>().map(VendorMenuItemModel.fromJson).toList()
          : const [];
    } catch (e) {
      throw CacheException('Failed to read cached menu: $e');
    }
  }

  @override
  Future<void> cacheMenu(List<VendorMenuItemModel> items) async {
    try {
      await _prefsBox.put(
        HiveBoxes.vendorMenuCacheKey,
        jsonEncode(items.map((i) => i.toJson()).toList()),
      );
    } catch (e) {
      throw CacheException('Failed to cache menu: $e');
    }
  }

  @override
  Future<void> clear() => _prefsBox.delete(HiveBoxes.vendorMenuCacheKey);
}
