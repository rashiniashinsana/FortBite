import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/cafe.dart';

class CafeCard extends StatelessWidget {
  const CafeCard({super.key, required this.cafe, this.onTap});

  final Cafe cafe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final availableItems = cafe.menuItems.where((i) => i.isAvailable).length;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 140,
              width: double.infinity,
              child: cafe.imageUrl.isEmpty
                  ? _fallbackImage()
                  : CachedNetworkImage(
                      imageUrl: cafe.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => _fallbackImage(),
                      errorWidget: (_, _, _) => _fallbackImage(),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(cafe.name, style: AppTheme.serif(fontSize: 20)),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.goldText),
                    ],
                  ),
                  const SizedBox(height: 4),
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
                      Text(
                        '$availableItems on menu',
                        style: textTheme.labelSmall?.copyWith(color: AppColors.goldText),
                      ),
                    ],
                  ),
                  if (cafe.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      cafe.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: 12),
                  CafeFeatureChips(cafe: cafe),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackImage() {
    return Image.asset(
      'assets/images/galle_fort_banner.png',
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(color: AppColors.warmCardSurface),
    );
  }
}

/// Amenity + dietary chips shared by the directory card and cafe detail page.
class CafeFeatureChips extends StatelessWidget {
  const CafeFeatureChips({super.key, required this.cafe});

  final Cafe cafe;

  @override
  Widget build(BuildContext context) {
    final badges = cafe.dietaryBadges;
    final chips = <Widget>[
      if (badges.isVegan) const _FeatureChip(label: 'Vegan', color: AppColors.onlineStatus),
      if (badges.isHalal) const _FeatureChip(label: 'Halal', color: AppColors.goldText),
      if (badges.isGlutenFree)
        const _FeatureChip(label: 'Gluten-free', color: AppColors.primaryEspresso),
      if (cafe.hasWifi) const _FeatureChip(icon: Icons.wifi_rounded, label: 'Wi-Fi'),
      if (cafe.hasAc) const _FeatureChip(icon: Icons.ac_unit_rounded, label: 'AC'),
      if (cafe.hasOutdoorSeating)
        const _FeatureChip(icon: Icons.deck_rounded, label: 'Outdoor Seating'),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 8, runSpacing: 6, children: chips);
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.label, this.icon, this.color});

  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? AppColors.primaryEspresso;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color == null ? AppColors.parchmentBackground : accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color == null ? AppColors.warmSandBorder : accent.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color == null ? AppColors.charcoalInk : accent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
