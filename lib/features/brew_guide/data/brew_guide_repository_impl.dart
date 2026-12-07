import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';
import '../domain/brew_guide_repository.dart';

class BrewGuideRepositoryImpl implements BrewGuideRepository {
  @override
  Future<Either<Failure, List<String>>> getBrewMethods() async {
    return const Right([
      'Galle Cinnamon V60 Pour-Over',
      'Colonial Brass Moka Pot',
      'Kandy Highland Cold Brew',
    ]);
  }
}
