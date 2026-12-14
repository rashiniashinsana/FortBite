import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/brew_recipe.dart';
import '../../domain/repositories/brew_guide_repository.dart';

class BrewGuideRepositoryImpl implements BrewGuideRepository {
  static const List<BrewRecipe> _offlineHeritageRecipes = [
    BrewRecipe(
      id: 'ceylon-spiced-iced',
      title: 'Ceylon Spiced Iced Coffee',
      origin: 'Matale & Galle Fort Blend',
      method: 'Chilled Espresso & Cinnamon Infusion',
      defaultCoffeeGrams: 18,
      ratioWaterPerGram: 12,
      totalSeconds: 180,
      description: 'Double-strength medium roast steeped with Alba cinnamon bark and poured over cracked ice.',
      stages: [
        BrewStage(label: 'Spice & Bloom', startSecond: 0, endSecond: 40),
        BrewStage(label: 'Slow Extraction', startSecond: 40, endSecond: 135),
        BrewStage(label: 'Ice Chill & Swirl', startSecond: 135, endSecond: 180),
      ],
    ),
    BrewRecipe(
      id: 'cardamom-cold-brew',
      title: 'Cardamom Cold Brew',
      origin: 'Kandy Highlands',
      method: 'Coarse Immersion',
      defaultCoffeeGrams: 24,
      ratioWaterPerGram: 10,
      totalSeconds: 240,
      description: 'Crushed green cardamom pods layered with coarse highland grounds for a velvety, sweet finish.',
      stages: [
        BrewStage(label: 'Wet Grounds & Pods', startSecond: 0, endSecond: 50),
        BrewStage(label: 'Gentle Agitation', startSecond: 50, endSecond: 170),
        BrewStage(label: 'Decant & Filter', startSecond: 170, endSecond: 240),
      ],
    ),
    BrewRecipe(
      id: 'galle-pour-over',
      title: 'Galle Pour-Over',
      origin: 'Ratnapura Single Estate',
      method: 'V60 Cone Drip',
      defaultCoffeeGrams: 15,
      ratioWaterPerGram: 16,
      totalSeconds: 150,
      description: 'Crisp floral clarity with notes of jaggery and citrus peel, tuned for coastal humidity.',
      stages: [
        BrewStage(label: 'Bloom (45 ml)', startSecond: 0, endSecond: 35),
        BrewStage(label: 'Spiral Pour', startSecond: 35, endSecond: 105),
        BrewStage(label: 'Drawdown', startSecond: 105, endSecond: 150),
      ],
    ),
  ];

  @override
  Future<Either<Failure, List<BrewRecipe>>> getRecipes() async {
    return const Right(_offlineHeritageRecipes);
  }
}
