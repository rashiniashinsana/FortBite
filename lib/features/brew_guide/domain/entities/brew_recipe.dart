class BrewStage {
  const BrewStage({
    required this.label,
    required this.startSecond,
    required this.endSecond,
  });

  final String label;
  final int startSecond;
  final int endSecond;
}

class BrewRecipe {
  const BrewRecipe({
    required this.id,
    required this.title,
    required this.origin,
    required this.method,
    required this.defaultCoffeeGrams,
    required this.ratioWaterPerGram,
    required this.totalSeconds,
    required this.description,
    required this.stages,
  });

  final String id;
  final String title;
  final String origin;
  final String method;
  final int defaultCoffeeGrams;
  final int ratioWaterPerGram;
  final int totalSeconds;
  final String description;
  final List<BrewStage> stages;

  int waterMlFor(int coffeeGrams) => coffeeGrams * ratioWaterPerGram;
}
