import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.receipt_long_rounded,
              size: 48,
              color: AppColors.primaryEspresso,
            ),
            const SizedBox(height: 12),
            Text(
              'Offline Order Queue',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.espressoDark,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Orders placed inside Galle Fort ramparts are saved to Hive and automatically synced when connectivity returns.',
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
