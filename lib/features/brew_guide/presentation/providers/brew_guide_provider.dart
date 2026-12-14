import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/brew_guide_repository_impl.dart';
import '../../domain/entities/brew_recipe.dart';
import '../../domain/repositories/brew_guide_repository.dart';

final brewGuideRepositoryProvider = Provider<BrewGuideRepository>((ref) {
  return BrewGuideRepositoryImpl();
});

final brewRecipesProvider = FutureProvider<List<BrewRecipe>>((ref) async {
  final result = await ref.watch(brewGuideRepositoryProvider).getRecipes();
  return result.fold((failure) => throw failure, (recipes) => recipes);
});

class SelectedRecipeIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final selectedRecipeIndexProvider =
    NotifierProvider<SelectedRecipeIndexNotifier, int>(
      SelectedRecipeIndexNotifier.new,
    );

class CoffeeGramsNotifier extends Notifier<int> {
  @override
  int build() => 18;

  void setGrams(int grams) => state = grams.clamp(10, 60);
}

final coffeeGramsProvider = NotifierProvider<CoffeeGramsNotifier, int>(
  CoffeeGramsNotifier.new,
);
