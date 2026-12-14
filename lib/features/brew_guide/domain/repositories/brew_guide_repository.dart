import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/brew_recipe.dart';

abstract class BrewGuideRepository {
  Future<Either<Failure, List<BrewRecipe>>> getRecipes();
}
