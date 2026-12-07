import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';

abstract class FoodDirectoryRepository {
  Future<Either<Failure, List<String>>> getCafes();
}
