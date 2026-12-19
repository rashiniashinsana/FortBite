import 'package:hive_flutter/hive_flutter.dart';

import '../../features/food_directory/data/models/cafe_hive_model.dart';
import '../../features/orders/data/models/order_hive_model.dart';

abstract final class HiveBoxes {
  static const String cafesBox = 'cafes_box';
  static const String pendingOrdersBox = 'pending_orders_box';
  static const String userPreferencesBox = 'user_preferences_box';

  static const String authTokenKey = 'auth_user_token';
  static const String apiBaseUrlKey = 'api_base_url_override';
  static const String vendorMenuCacheKey = 'vendor_menu_cache';

  static Future<void> initBoxes() async {
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(CafeHiveModelAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(OrderHiveModelAdapter());
    }
    await Future.wait([
      Hive.openBox<dynamic>(cafesBox),
      Hive.openBox<dynamic>(pendingOrdersBox),
      Hive.openBox<dynamic>(userPreferencesBox),
    ]);
  }

  static Box<dynamic> get cafes => Hive.box<dynamic>(cafesBox);

  static Box<dynamic> get pendingOrders => Hive.box<dynamic>(pendingOrdersBox);

  static Box<dynamic> get userPreferences =>
      Hive.box<dynamic>(userPreferencesBox);
}
