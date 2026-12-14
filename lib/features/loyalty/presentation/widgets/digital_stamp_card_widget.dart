import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/loyalty_passport.dart';

class DigitalStampCardWidget extends StatelessWidget {
  const DigitalStampCardWidget({super.key, required this.passport});

  final LoyaltyPassport passport;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.espressoDark, AppColors.primaryEspresso],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.accentGold.withValues(alpha: 0.65),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.espressoDark.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_rounded,
                color: AppColors.accentGold,
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Galle Fort Collector Passport',
                  style: textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentGold.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${passport.stampsCount}/${passport.totalSlots}',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.accentGold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '5 stamps = 1 free artisan coffee across FortBite roasters',
            style: textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 18),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: passport.totalSlots,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, index) {
              final isStamped = index < passport.stampsCount;
              final isFreeRewardSlot =
                  index == passport.freeCoffeeThreshold - 1;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                decoration: BoxDecoration(
                  color: isStamped
                      ? AppColors.accentGold
                      : Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isStamped
                        ? AppColors.accentGold
                        : isFreeRewardSlot
                        ? AppColors.accentGold.withValues(alpha: 0.7)
                        : Colors.white.withValues(alpha: 0.24),
                    width: isFreeRewardSlot ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isFreeRewardSlot
                          ? Icons.free_breakfast_rounded
                          : isStamped
                          ? Icons.local_cafe_rounded
                          : Icons.coffee_outlined,
                      size: 24,
                      color: isStamped
                          ? AppColors.espressoDark
                          : AppColors.accentGold.withValues(alpha: 0.85),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isFreeRewardSlot ? 'FREE' : '#${index + 1}',
                      style: textTheme.labelSmall?.copyWith(
                        color: isStamped
                            ? AppColors.espressoDark
                            : Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
