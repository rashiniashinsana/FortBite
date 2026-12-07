import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';

abstract class BrewGuideRepository {
  Future<Either<Failure, List<String>>> getBrewMethods();
}
