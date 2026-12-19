import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../orders/data/models/order_hive_model.dart';
import '../../../orders/domain/entities/order.dart';
import '../models/vendor_menu_item_model.dart';

abstract class VendorRemoteDataSource {
  Future<List<VendorMenuItemModel>> getMenuItems();
  Future<VendorMenuItemModel> createMenuItem(VendorMenuItemModel item);
  Future<VendorMenuItemModel> updateMenuItem(VendorMenuItemModel item);
  Future<void> deleteMenuItem(int id);
  Future<List<OrderEntity>> getCafeOrders();
  Future<OrderEntity> updateOrderStatus(String orderUuid, OrderStatus status);
}

class VendorRemoteDataSourceImpl implements VendorRemoteDataSource {
  const VendorRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<VendorMenuItemModel>> getMenuItems() {
    return guardRemote(() async {
      final response = await _dio.get<dynamic>(ApiEndpoints.vendorMenuItems);
      return extractList(response.data, 'menu items')
          .whereType<Map<String, dynamic>>()
          .map(VendorMenuItemModel.fromJson)
          .toList();
    });
  }

  @override
  Future<VendorMenuItemModel> createMenuItem(VendorMenuItemModel item) {
    return guardRemote(() async {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.vendorMenuItems,
        data: item.toJson()..remove('id'),
      );
      return VendorMenuItemModel.fromJson(extractMap(response.data, 'menu item'));
    });
  }

  @override
  Future<VendorMenuItemModel> updateMenuItem(VendorMenuItemModel item) {
    return guardRemote(() async {
      final response = await _dio.put<dynamic>(
        ApiEndpoints.vendorMenuItem(item.entity.id),
        data: item.toJson()..remove('id'),
      );
      return VendorMenuItemModel.fromJson(extractMap(response.data, 'menu item'));
    });
  }

  @override
  Future<void> deleteMenuItem(int id) {
    return guardRemote(() => _dio.delete<dynamic>(ApiEndpoints.vendorMenuItem(id)));
  }

  @override
  Future<List<OrderEntity>> getCafeOrders() {
    return guardRemote(() async {
      final response = await _dio.get<dynamic>(ApiEndpoints.vendorOrders);
      return extractList(response.data, 'cafe orders')
          .whereType<Map<String, dynamic>>()
          .map((json) => OrderHiveModel.fromJson(json).toEntity())
          .toList();
    });
  }

  @override
  Future<OrderEntity> updateOrderStatus(String orderUuid, OrderStatus status) {
    return guardRemote(() async {
      final response = await _dio.patch<dynamic>(
        ApiEndpoints.vendorOrderStatus(orderUuid),
        data: {'status': status.name},
      );
      return OrderHiveModel.fromJson(extractMap(response.data, 'order')).toEntity();
    });
  }
}
