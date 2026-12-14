import 'package:dio/dio.dart';

import '../../../../core/errors/exceptions.dart';
import '../models/vendor_menu_item_model.dart';

abstract class VendorRemoteDataSource {
  Future<List<VendorMenuItemModel>> getMenuItems();
  Future<VendorMenuItemModel> createMenuItem(VendorMenuItemModel item);
  Future<VendorMenuItemModel> updateMenuItem(VendorMenuItemModel item);
  Future<void> deleteMenuItem(int id);
}

class VendorRemoteDataSourceImpl implements VendorRemoteDataSource {
  const VendorRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  static const String _basePath = '/api/v1/vendor/menu-items';

  @override
  Future<List<VendorMenuItemModel>> getMenuItems() async {
    try {
      final response = await _dio.get<dynamic>(_basePath);
      final rawList = _extractList(response.data);
      return rawList
          .whereType<Map<String, dynamic>>()
          .map(VendorMenuItemModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(e.toString());
    }
  }

  @override
  Future<VendorMenuItemModel> createMenuItem(VendorMenuItemModel item) async {
    try {
      final response = await _dio.post<dynamic>(_basePath, data: item.toJson());
      final map = _extractMap(response.data);
      return map != null ? VendorMenuItemModel.fromJson(map) : item;
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(e.toString());
    }
  }

  @override
  Future<VendorMenuItemModel> updateMenuItem(VendorMenuItemModel item) async {
    try {
      final response = await _dio.put<dynamic>(
        '$_basePath/${item.id}',
        data: item.toJson(),
      );
      final map = _extractMap(response.data);
      return map != null ? VendorMenuItemModel.fromJson(map) : item;
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> deleteMenuItem(int id) async {
    try {
      await _dio.delete<dynamic>('$_basePath/$id');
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
      final nested = data['data'] ?? data['items'];
      if (nested is List) return nested;
    }
    throw const ServerException('Unexpected response format for menu items.');
  }

  Map<String, dynamic>? _extractMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      final nested = data['data'] ?? data['item'];
      if (nested is Map<String, dynamic>) return nested;
      return data;
    }
    return null;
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
