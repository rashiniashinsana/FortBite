import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class LoyaltyScreen extends StatelessWidget {
  const LoyaltyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.loyalty_rounded,
              size: 48,
              color: AppColors.accentGold,
            ),
            const SizedBox(height: 12),
            Text(
              'FortBite Passport',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.espressoDark,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Collect digital stamps across participating Galle Fort roasters and bakeries.',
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
