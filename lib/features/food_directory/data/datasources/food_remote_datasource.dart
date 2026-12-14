import 'package:dio/dio.dart';

import '../../../../core/errors/exceptions.dart';
import '../models/cafe_model.dart';

abstract class FoodRemoteDataSource {
  Future<List<CafeModel>> getCafes();
  Future<CafeModel> getCafeById(int id);
}

class FoodRemoteDataSourceImpl implements FoodRemoteDataSource {
  const FoodRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  static const String _cafesPath = '/api/v1/cafes';

  @override
  Future<List<CafeModel>> getCafes() async {
    try {
      final response = await _dio.get<dynamic>(_cafesPath);
      final rawList = _extractList(response.data);
      return rawList
          .whereType<Map<String, dynamic>>()
          .map(CafeModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(e.toString());
    }
  }

  @override
  Future<CafeModel> getCafeById(int id) async {
    try {
      final response = await _dio.get<dynamic>('$_cafesPath/$id');
      final rawMap = _extractMap(response.data);
      if (rawMap == null) {
        throw ServerException('Cafe $id not found.', response.statusCode);
      }
      return CafeModel.fromJson(rawMap);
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
      final nested = data['data'] ?? data['cafes'];
      if (nested is List) return nested;
    }
    throw const ServerException('Unexpected response format for cafes.');
  }

  Map<String, dynamic>? _extractMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      final nested = data['data'] ?? data['cafe'];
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
