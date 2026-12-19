import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../models/cafe_model.dart';

abstract class FoodRemoteDataSource {
  Future<List<CafeModel>> getCafes();
  Future<CafeModel> getCafeById(int id);
}

class FoodRemoteDataSourceImpl implements FoodRemoteDataSource {
  const FoodRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<CafeModel>> getCafes() {
    return guardRemote(() async {
      final response = await _dio.get<dynamic>(ApiEndpoints.cafes);
      return extractList(response.data, 'cafes')
          .whereType<Map<String, dynamic>>()
          .map(CafeModel.fromJson)
          .toList();
    });
  }

  @override
  Future<CafeModel> getCafeById(int id) {
    return guardRemote(() async {
      final response = await _dio.get<dynamic>('${ApiEndpoints.cafes}/$id');
      final map = extractMap(response.data, 'cafe');
      if (map['id'] == null) throw ServerException('Cafe $id not found.', 404);
      return CafeModel.fromJson(map);
    });
  }
}
