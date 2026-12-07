import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class BrewGuideScreen extends StatelessWidget {
  const BrewGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.coffee_maker_rounded,
              size: 48,
              color: AppColors.primaryEspresso,
            ),
            const SizedBox(height: 12),
            Text(
              'Artisan Brew Guide',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.espressoDark,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Step-by-step Ceylon single-origin brew timers and grind ratios available offline.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedUmber,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
