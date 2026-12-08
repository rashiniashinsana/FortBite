import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/cafe.dart';

abstract class FoodDirectoryRepository {
  Future<Either<Failure, List<Cafe>>> getCafes();

  Future<Either<Failure, Cafe>> getCafeById(int id);

  Future<Either<Failure, List<Cafe>>> searchCafes({
    String? query,
    bool? isVegan,
  });
}
