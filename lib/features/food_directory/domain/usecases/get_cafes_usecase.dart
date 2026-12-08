import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/cafe.dart';
import '../repositories/food_directory_repository.dart';

class GetCafesUseCase {
  const GetCafesUseCase(this._repository);

  final FoodDirectoryRepository _repository;

  Future<Either<Failure, List<Cafe>>> call() {
    return _repository.getCafes();
  }
}
