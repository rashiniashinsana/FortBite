import 'package:dio/dio.dart';

import '../../../../core/errors/exceptions.dart';
import '../models/order_hive_model.dart';

abstract class OrderRemoteDataSource {
  Future<void> syncOrders(List<OrderHiveModel> orders);
  Future<List<OrderHiveModel>> getOrderHistory(String userId);
  Future<void> cancelOrder(String orderUuid);
}

class OrderRemoteDataSourceImpl implements OrderRemoteDataSource {
  const OrderRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<void> syncOrders(List<OrderHiveModel> orders) async {
    if (orders.isEmpty) return;
    try {
      await _dio.post<dynamic>(
        '/api/v1/orders/sync',
        data: {'orders': orders.map((order) => order.toJson()).toList()},
      );
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<OrderHiveModel>> getOrderHistory(String userId) async {
    try {
      final response = await _dio.get<dynamic>('/api/v1/orders/user/$userId');
      final rawList = _extractList(response.data);
      return rawList
          .whereType<Map<String, dynamic>>()
          .map(OrderHiveModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> cancelOrder(String orderUuid) async {
    try {
      await _dio.delete<dynamic>('/api/v1/orders/$orderUuid');
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(e.toString());
    }
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map<String, dynamic>) {
      final nested = data['data'] ?? data['orders'];
      if (nested is List) return nested;
    }
    throw const ServerException(
      'Unexpected response format for order history.',
    );
  }

  AppException _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return NetworkException(e.message ?? 'Network connection error.');
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final data = e.response?.data;
        final message =
            data is Map<String, dynamic> && data['message'] is String
            ? data['message'] as String
            : 'Server returned status $statusCode.';
        return ServerException(message, statusCode);
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.unknown:
        return ServerException(e.message ?? 'Unexpected network failure.');
    }
  }
}
