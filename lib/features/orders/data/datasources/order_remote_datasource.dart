import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../domain/entities/order.dart';
import '../models/order_hive_model.dart';

class OrderSyncResult {
  const OrderSyncResult({required this.orderUuid, required this.outcome, this.serverCopy});

  final String orderUuid;
  final SyncOutcome outcome;
  final OrderHiveModel? serverCopy;
}

abstract class OrderRemoteDataSource {
  Future<List<OrderSyncResult>> syncOrders(List<OrderHiveModel> orders);
  Future<List<OrderHiveModel>> getOrderHistory();
}

class OrderRemoteDataSourceImpl implements OrderRemoteDataSource {
  const OrderRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<OrderSyncResult>> syncOrders(List<OrderHiveModel> orders) {
    if (orders.isEmpty) return Future.value(const []);
    return guardRemote(() async {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.ordersSync,
        data: {'orders': orders.map((order) => order.toJson()).toList()},
      );
      final data = response.data;
      final results = data is Map<String, dynamic> && data['results'] is List
          ? data['results'] as List
          : const [];
      return results.whereType<Map<String, dynamic>>().map((raw) {
        final order = raw['order'];
        return OrderSyncResult(
          orderUuid: raw['order_uuid'].toString(),
          outcome: SyncOutcome.fromApi(raw['result'] as String?),
          serverCopy: order is Map<String, dynamic> ? OrderHiveModel.fromJson(order) : null,
        );
      }).toList();
    });
  }

  @override
  Future<List<OrderHiveModel>> getOrderHistory() {
    return guardRemote(() async {
      final response = await _dio.get<dynamic>(ApiEndpoints.myOrders);
      return extractList(response.data, 'order history')
          .whereType<Map<String, dynamic>>()
          .map(OrderHiveModel.fromJson)
          .toList();
    });
  }
}
