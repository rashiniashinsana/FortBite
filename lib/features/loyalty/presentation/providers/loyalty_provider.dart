import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/hive_boxes.dart';
import '../../data/datasources/loyalty_local_datasource.dart';
import '../../data/repositories/loyalty_repository_impl.dart';
import '../../domain/entities/loyalty_passport.dart';
import '../../domain/repositories/loyalty_repository.dart';

final loyaltyLocalDatasourceProvider = Provider<LoyaltyLocalDataSource>((ref) {
  return LoyaltyLocalDataSourceImpl(HiveBoxes.userPreferences);
});

final loyaltyRepositoryProvider = Provider<LoyaltyRepository>((ref) {
  return LoyaltyRepositoryImpl(ref.watch(loyaltyLocalDatasourceProvider));
});

class LoyaltyNotifier extends AsyncNotifier<LoyaltyPassport> {
  @override
  Future<LoyaltyPassport> build() async {
    final result = await ref.read(loyaltyRepositoryProvider).getPassport();
    return result.fold((failure) => throw failure, (passport) => passport);
  }

  Future<void> addStamp() async {
    final result = await ref.read(loyaltyRepositoryProvider).addStamp();
    result.fold(
      (failure) => state = AsyncError(failure, StackTrace.current),
      (updated) => state = AsyncData(updated),
    );
  }

  Future<String?> redeemFreeCoffee() async {
    final result = await ref.read(loyaltyRepositoryProvider).redeemFreeCoffee();
    return result.fold((failure) => failure.message, (updated) {
      state = AsyncData(updated);
      return null;
    });
  }
}

final loyaltyProvider = AsyncNotifierProvider<LoyaltyNotifier, LoyaltyPassport>(
  LoyaltyNotifier.new,
);
