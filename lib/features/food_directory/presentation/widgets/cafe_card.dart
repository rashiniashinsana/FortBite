import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/cafe.dart';

class CafeCard extends StatelessWidget {
  const CafeCard({super.key, required this.cafe, this.onTap});

  final Cafe cafe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final badges = cafe.dietaryBadges;

    return Card(
      color: AppColors.warmCardSurface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.warmSandBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (cafe.imageUrl.isNotEmpty)
              SizedBox(
                height: 148,
                width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: cafe.imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => _imagePlaceholder(),
                  errorWidget: (context, url, error) => _imagePlaceholder(),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          cafe.name,
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.espressoDark,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (badges.isVegan || badges.isHalal) ...[
                        const SizedBox(width: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (badges.isVegan)
                              const _DietaryBadge(
                                label: 'Vegan',
                                color: AppColors.onlineStatus,
                              ),
                            if (badges.isHalal)
                              const _DietaryBadge(
                                label: 'Halal',
                                color: AppColors.accentGold,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 15,
                        color: AppColors.terracotta,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          cafe.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.mutedUmber,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (cafe.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      cafe.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.charcoalInk,
                      ),
                    ),
                  ],
                  if (cafe.hasWifi || cafe.hasAc || cafe.hasOutdoorSeating) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (cafe.hasWifi)
                          const _AmenityChip(
                            icon: Icons.wifi_rounded,
                            label: 'Wi-Fi',
                          ),
                        if (cafe.hasAc)
                          const _AmenityChip(
                            icon: Icons.ac_unit_rounded,
                            label: 'AC',
                          ),
                        if (cafe.hasOutdoorSeating)
                          const _AmenityChip(
                            icon: Icons.deck_rounded,
                            label: 'Outdoor Seating',
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppColors.primaryEspresso.withValues(alpha: 0.1),
      alignment: Alignment.center,
      child: const Icon(
        Icons.local_cafe_rounded,
        size: 36,
        color: AppColors.primaryEspresso,
      ),
    );
  }
}

class _DietaryBadge extends StatelessWidget {
  const _DietaryBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.espressoDark,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AmenityChip extends StatelessWidget {
  const _AmenityChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.parchmentBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.warmSandBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primaryEspresso),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.charcoalInk,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
