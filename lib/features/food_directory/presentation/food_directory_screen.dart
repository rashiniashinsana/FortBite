import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class FoodDirectoryScreen extends StatelessWidget {
  const FoodDirectoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Galle Fort Artisan Directory',
          style: textTheme.headlineSmall?.copyWith(
            color: AppColors.espressoDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Curated colonial courtyard cafes, specialty roasters, and heritage kitchens — cached locally for rampart walks.',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.mutedUmber),
        ),
        const SizedBox(height: 20),
        _DirectoryCard(
          name: 'Pedlar Street Roasters',
          subtitle: 'Single-origin Ceylon espresso & cardamom pastries',
          tag: 'Offline Ready',
        ),
        const SizedBox(height: 12),
        _DirectoryCard(
          name: 'Rampart Courtyard Cafe',
          subtitle: 'Dutch-period verandah dining & cold brew tonics',
          tag: 'Offline Ready',
        ),
      ],
    );
  }
}

class _DirectoryCard extends StatelessWidget {
  const _DirectoryCard({
    required this.name,
    required this.subtitle,
    required this.tag,
  });

  final String name;
  final String subtitle;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.creamSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.warmSandBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primaryEspresso.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.local_cafe_rounded,
                color: AppColors.primaryEspresso,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.charcoalInk,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedUmber,
                        ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.accentGold.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                tag,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.espressoDark,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
