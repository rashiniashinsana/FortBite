import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../providers/loyalty_provider.dart';
import '../widgets/digital_stamp_card_widget.dart';

class LoyaltyPassportScreen extends ConsumerWidget {
  const LoyaltyPassportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passportAsync = ref.watch(loyaltyProvider);
    final textTheme = Theme.of(context).textTheme;

    return passportAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primaryEspresso),
      ),
      error: (error, _) => Center(
        child: Text(error is Failure ? error.message : error.toString()),
      ),
      data: (passport) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DigitalStampCardWidget(passport: passport),
            const SizedBox(height: 18),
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
                      passport.canRedeemFreeCoffee
                          ? 'Free Coffee Unlocked!'
                          : '${passport.stampsRemaining} more stamp${passport.stampsRemaining == 1 ? '' : 's'} for a free coffee',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.espressoDark,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Stamps are stored offline in Hive so you can show your pass inside thick rampart cafes.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedUmber,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                passport.stampsCount >= passport.totalSlots
                                ? null
                                : () => ref
                                      .read(loyaltyProvider.notifier)
                                      .addStamp(),
                            icon: const Icon(Icons.add_circle_outline_rounded),
                            label: const Text('Collect Stamp'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: passport.canRedeemFreeCoffee
                                ? () async {
                                    final err = await ref
                                        .read(loyaltyProvider.notifier)
                                        .redeemFreeCoffee();
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          err ?? 'Free coffee redeemed!',
                                        ),
                                        backgroundColor: err != null
                                            ? AppColors.terracotta
                                            : AppColors.onlineStatus,
                                      ),
                                    );
                                  }
                                : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryEspresso,
                            ),
                            icon: const Icon(Icons.card_giftcard_rounded),
                            label: const Text('Redeem Free'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              tileColor: AppColors.creamSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.warmSandBorder),
              ),
              leading: const Icon(
                Icons.emoji_events_outlined,
                color: AppColors.accentGold,
              ),
              title: const Text('Free Coffees Redeemed'),
              trailing: Text(
                '${passport.redeemedCoffees}',
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.primaryEspresso,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
