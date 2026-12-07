import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_colors.dart';
import '../network/network_info.dart';

class CustomStatusBanner extends ConsumerWidget {
  const CustomStatusBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivityAsync = ref.watch(connectivityStatusProvider);

    final isOnline = connectivityAsync.when(
      data: (connected) => connected,
      loading: () => true,
      error: (_, _) => false,
    );

    final backgroundColor =
        isOnline ? AppColors.onlineBannerBg : AppColors.offlineBannerBg;
    final accentColor =
        isOnline ? AppColors.onlineStatus : AppColors.offlineStatus;
    final icon = isOnline ? Icons.sync_rounded : Icons.wifi_off_rounded;
    final label = isOnline
        ? 'Online - Rampart Sync Active'
        : 'Deep Indoors: Switch to Rampart Offline Mode';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          bottom: BorderSide(
            color: accentColor.withValues(alpha: 0.25),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: accentColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            icon,
            size: 16,
            color: accentColor,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
