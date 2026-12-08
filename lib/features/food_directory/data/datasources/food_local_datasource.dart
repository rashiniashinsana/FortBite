import 'package:hive/hive.dart';

import '../../../../core/errors/exceptions.dart';
import '../models/cafe_hive_model.dart';

abstract class FoodLocalDataSource {
  Future<List<CafeHiveModel>> getCachedCafes();
  Future<CafeHiveModel?> getCachedCafeById(int id);
  Future<void> cacheCafes(List<CafeHiveModel> cafes);
  Future<void> cacheCafe(CafeHiveModel cafe);
}

class FoodLocalDataSourceImpl implements FoodLocalDataSource {
  const FoodLocalDataSourceImpl(this._cafesBox);

  final Box<dynamic> _cafesBox;

  @override
  Future<List<CafeHiveModel>> getCachedCafes() async {
    try {
      return _cafesBox.values.whereType<CafeHiveModel>().toList();
    } catch (e) {
      throw CacheException('Failed to read cached cafes: $e');
    }
  }

  @override
  Future<CafeHiveModel?> getCachedCafeById(int id) async {
    try {
      final value = _cafesBox.get(id);
      return value is CafeHiveModel ? value : null;
    } catch (e) {
      throw CacheException('Failed to read cafe $id from cache: $e');
    }
  }

  @override
  Future<void> cacheCafes(List<CafeHiveModel> cafes) async {
    try {
      await _cafesBox.clear();
      final entries = <int, CafeHiveModel>{
        for (final cafe in cafes) cafe.id: cafe,
      };
      await _cafesBox.putAll(entries);
    } catch (e) {
      throw CacheException('Failed to cache cafes locally: $e');
    }
  }

  @override
  Future<void> cacheCafe(CafeHiveModel cafe) async {
    try {
      await _cafesBox.put(cafe.id, cafe);
    } catch (e) {
      throw CacheException('Failed to cache cafe ${cafe.id}: $e');
    }
  }
}
