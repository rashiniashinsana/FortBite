import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';
import '../domain/food_directory_repository.dart';

class FoodDirectoryRepositoryImpl implements FoodDirectoryRepository {
  @override
  Future<Either<Failure, List<String>>> getCafes() async {
    return const Right([
      'Pedlar Street Roasters',
      'Rampart Courtyard Cafe',
      'Lighthouse Espresso Bar',
    ]);
  }
}
