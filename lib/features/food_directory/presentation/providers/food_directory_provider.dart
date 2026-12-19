import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/storage/hive_boxes.dart';
import '../../data/datasources/food_local_datasource.dart';
import '../../data/datasources/food_remote_datasource.dart';
import '../../data/repositories/food_directory_repository_impl.dart';
import '../../domain/entities/cafe.dart';
import '../../domain/repositories/food_directory_repository.dart';
import '../../domain/usecases/get_cafes_usecase.dart';

final foodRemoteDatasourceProvider = Provider<FoodRemoteDataSource>((ref) {
  return FoodRemoteDataSourceImpl(ref.watch(dioProvider));
});

final foodLocalDatasourceProvider = Provider<FoodLocalDataSource>((ref) {
  return FoodLocalDataSourceImpl(HiveBoxes.cafes);
});

final foodDirectoryRepositoryProvider = Provider<FoodDirectoryRepository>((
  ref,
) {
  return FoodDirectoryRepositoryImpl(
    remoteDataSource: ref.watch(foodRemoteDatasourceProvider),
    localDataSource: ref.watch(foodLocalDatasourceProvider),
    networkInfo: ref.watch(networkInfoProvider),
  );
});

final getCafesUseCaseProvider = Provider<GetCafesUseCase>((ref) {
  return GetCafesUseCase(ref.watch(foodDirectoryRepositoryProvider));
});

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;

  void clear() => state = '';
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

class VeganOnlyNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final veganOnlyProvider = NotifierProvider<VeganOnlyNotifier, bool>(
  VeganOnlyNotifier.new,
);

class HalalOnlyNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final halalOnlyProvider = NotifierProvider<HalalOnlyNotifier, bool>(
  HalalOnlyNotifier.new,
);

class FoodDirectoryNotifier extends AsyncNotifier<List<Cafe>> {
  @override
  Future<List<Cafe>> build() => _fetchCafes();

  Future<List<Cafe>> _fetchCafes() async {
    final useCase = ref.read(getCafesUseCaseProvider);
    final result = await useCase();
    return result.fold((failure) => throw failure, (cafes) => cafes);
  }

  Future<void> refresh({bool forceRefresh = true}) async {
    if (forceRefresh) {
      state = const AsyncLoading();
    }
    state = await AsyncValue.guard(_fetchCafes);
  }
}

final foodDirectoryProvider =
    AsyncNotifierProvider<FoodDirectoryNotifier, List<Cafe>>(
      FoodDirectoryNotifier.new,
    );

final filteredCafesProvider = Provider<AsyncValue<List<Cafe>>>((ref) {
  final cafesAsync = ref.watch(foodDirectoryProvider);
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  final veganOnly = ref.watch(veganOnlyProvider);
  final halalOnly = ref.watch(halalOnlyProvider);

  return cafesAsync.whenData((cafes) {
    return cafes.where((cafe) {
      final matchesQuery =
          query.isEmpty ||
          cafe.name.toLowerCase().contains(query) ||
          cafe.address.toLowerCase().contains(query) ||
          cafe.description.toLowerCase().contains(query);
      final matchesVegan = !veganOnly || cafe.dietaryBadges.isVegan;
      final matchesHalal = !halalOnly || cafe.dietaryBadges.isHalal;
      return matchesQuery && matchesVegan && matchesHalal;
    }).toList();
  });
});

/// Looks a cafe up in the loaded (or Hive-cached) directory, so detail pages work offline.
final cafeByIdProvider = Provider.family<AsyncValue<Cafe?>, int>((ref, id) {
  return ref.watch(foodDirectoryProvider).whenData((cafes) {
    for (final cafe in cafes) {
      if (cafe.id == id) return cafe;
    }
    return null;
  });
});
