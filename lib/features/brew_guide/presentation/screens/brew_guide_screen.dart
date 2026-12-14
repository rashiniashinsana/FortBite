import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../providers/brew_guide_provider.dart';
import '../widgets/custom_brew_timer_widget.dart';

class BrewGuideScreen extends ConsumerWidget {
  const BrewGuideScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipesAsync = ref.watch(brewRecipesProvider);
    final selectedIndex = ref.watch(selectedRecipeIndexProvider);
    final coffeeGrams = ref.watch(coffeeGramsProvider);
    final textTheme = Theme.of(context).textTheme;

    return recipesAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primaryEspresso),
      ),
      error: (error, _) => Center(child: Text(error.toString())),
      data: (recipes) {
        final safeIndex = selectedIndex.clamp(0, recipes.length - 1);
        final recipe = recipes[safeIndex];
        final waterMl = recipe.waterMlFor(coffeeGrams);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Galle Heritage Brew Guide',
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.espressoDark,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Offline artisan recipes tuned for Ceylon single-origin beans.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.mutedUmber,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recipes.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = recipes[index];
                  final isSelected = index == safeIndex;
                  return ChoiceChip(
                    label: Text(item.title),
                    selected: isSelected,
                    onSelected: (_) {
                      ref
                          .read(selectedRecipeIndexProvider.notifier)
                          .select(index);
                      ref
                          .read(coffeeGramsProvider.notifier)
                          .setGrams(item.defaultCoffeeGrams);
                    },
                    selectedColor: AppColors.primaryEspresso.withValues(
                      alpha: 0.16,
                    ),
                    backgroundColor: AppColors.creamSurface,
                    side: BorderSide(
                      color: isSelected
                          ? AppColors.primaryEspresso
                          : AppColors.warmSandBorder,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: AppColors.warmCardSurface,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.warmSandBorder),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.origin,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.terracotta,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      recipe.method,
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.espressoDark,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      recipe.description,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.charcoalInk,
                      ),
                    ),
                    const Divider(height: 24, color: AppColors.warmSandBorder),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Brew Ratio Calculator (1:${recipe.ratioWaterPerGram})',
                          style: textTheme.titleSmall?.copyWith(
                            color: AppColors.espressoDark,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${coffeeGrams}g → $waterMl ml',
                          style: textTheme.titleSmall?.copyWith(
                            color: AppColors.primaryEspresso,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: coffeeGrams.toDouble(),
                      min: 10,
                      max: 45,
                      divisions: 35,
                      activeColor: AppColors.primaryEspresso,
                      inactiveColor: AppColors.warmSandBorder,
                      label: '${coffeeGrams}g',
                      onChanged: (value) => ref
                          .read(coffeeGramsProvider.notifier)
                          .setGrams(value.round()),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            CustomBrewTimerWidget(recipe: recipe),
          ],
        );
      },
    );
  }
}
