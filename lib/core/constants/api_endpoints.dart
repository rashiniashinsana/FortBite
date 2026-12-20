import 'package:flutter/foundation.dart';

abstract final class ApiEndpoints {
  /// Server root, overridable at build time:
  /// `flutter build apk --dart-define=API_BASE_URL=http://192.168.1.20:3000`
  /// and at runtime from the Profile screen. Release builds use the hosted HTTPS API;
  /// otherwise 10.0.2.2 is the Android emulator's host.
  static const String defaultServerUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: kReleaseMode ? 'https://fortbite-galle.vercel.app' : 'http://10.0.2.2:3000',
  );

  static const String _v1 = '/api/v1';

  static const String login = '$_v1/auth/login';
  static const String register = '$_v1/auth/register';
  static const String cafes = '$_v1/cafes';
  static const String ordersSync = '$_v1/orders/sync';
  static const String myOrders = '$_v1/orders/mine';
  static String order(String orderUuid) => '$_v1/orders/$orderUuid';
  static const String vendorMenuItems = '$_v1/vendor/menu-items';
  static String vendorMenuItem(int id) => '$vendorMenuItems/$id';
  static const String vendorOrders = '$_v1/vendor/orders';
  static String vendorOrderStatus(String orderUuid) =>
      '$vendorOrders/$orderUuid/status';
}
