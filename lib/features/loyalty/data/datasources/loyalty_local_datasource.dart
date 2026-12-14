import 'package:hive/hive.dart';

import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/loyalty_passport.dart';

abstract class LoyaltyLocalDataSource {
  Future<LoyaltyPassport> getPassport();
  Future<LoyaltyPassport> savePassport(LoyaltyPassport passport);
}

class LoyaltyLocalDataSourceImpl implements LoyaltyLocalDataSource {
  const LoyaltyLocalDataSourceImpl(this._prefsBox);

  final Box<dynamic> _prefsBox;

  static const String _stampsKey = 'loyalty_stamps_count';
  static const String _redeemedKey = 'loyalty_redeemed_coffees';

  @override
  Future<LoyaltyPassport> getPassport() async {
    try {
      final stamps = (_prefsBox.get(_stampsKey) as int?) ?? 3;
      final redeemed = (_prefsBox.get(_redeemedKey) as int?) ?? 0;
      return LoyaltyPassport(
        stampsCount: stamps.clamp(0, 6),
        redeemedCoffees: redeemed,
      );
    } catch (e) {
      throw CacheException('Failed to load offline loyalty passport: $e');
    }
  }

  @override
  Future<LoyaltyPassport> savePassport(LoyaltyPassport passport) async {
    try {
      await _prefsBox.put(_stampsKey, passport.stampsCount);
      await _prefsBox.put(_redeemedKey, passport.redeemedCoffees);
      return passport;
    } catch (e) {
      throw CacheException('Failed to persist loyalty stamps: $e');
    }
  }
}
