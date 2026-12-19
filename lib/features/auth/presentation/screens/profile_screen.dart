import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_status_banner.dart';
import '../../../../core/widgets/fort_brand.dart';
import '../../../../core/widgets/fort_feedback.dart';
import '../../../../core/widgets/fort_form_controls.dart';
import '../../../food_directory/presentation/providers/food_directory_provider.dart';
import '../../../orders/presentation/providers/cart_and_order_provider.dart';
import '../../domain/entities/auth_user.dart';
import '../providers/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _editServerUrl(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: ref.read(apiBaseUrlProvider));
    final formKey = GlobalKey<FormState>();
    final url = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.creamSurface,
        title: Text('FortBite server', style: AppTheme.serif(fontSize: 20)),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(hintText: 'http://192.168.1.20:3000'),
            validator: Validators.serverUrl,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(''),
            child: const Text('Reset default'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(controller.text);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (url == null) return;
    final notifier = ref.read(apiBaseUrlProvider.notifier);
    url.isEmpty ? await notifier.reset() : await notifier.setUrl(url);
    ref.invalidate(foodDirectoryProvider);
    if (context.mounted) showFortSnackBar(context, 'Server set to ${ref.read(apiBaseUrlProvider)}');
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref, bool hasQueued) async {
    final confirmed = await confirmFortAction(
      context,
      title: 'Sign out?',
      message: hasQueued
          ? 'You have orders waiting to sync. They stay on this phone and sync next time you sign in.'
          : 'You can keep browsing in Offline Guest Mode any time.',
      confirmLabel: 'Sign out',
    );
    if (!confirmed) return;
    await ref.read(authProvider.notifier).logout();
    if (context.mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final serverUrl = ref.watch(apiBaseUrlProvider);
    final pending = user.isVendor ? 0 : ref.watch(pendingSyncCountProvider);
    final cafeName = user.cafeId == null
        ? null
        : ref.watch(cafeByIdProvider(user.cafeId!)).value?.name;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const FortAppBar(title: 'Profile'),
      body: ListView(
        children: [
          const CustomStatusBanner(),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.goldSoft,
                  child: user.isGuest
                      ? const Icon(Icons.wifi_off_rounded, color: AppColors.goldText, size: 34)
                      : Text(user.initials, style: AppTheme.serif(fontSize: 28)),
                ),
                const SizedBox(height: 12),
                Text(user.isGuest ? 'Offline Guest' : user.name, style: AppTheme.serif(fontSize: 24)),
                if (user.email.isNotEmpty)
                  Text(user.email, style: textTheme.bodyMedium?.copyWith(color: AppColors.mutedUmber)),
                const SizedBox(height: 8),
                StatusPill(
                  label: user.isGuest ? 'Guest mode' : user.role.label,
                  color: user.isVendor ? AppColors.primaryEspresso : AppColors.goldText,
                ),
              ],
            ),
          ),
          if (user.isGuest)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FortActionTile(
                icon: Icons.person_add_alt_1_outlined,
                title: 'Create an account',
                subtitle: 'Send your queued guest orders to cafes and keep your history',
                onTap: () => ref.read(authProvider.notifier).logout(),
              ),
            ),
          const SizedBox(height: 8),
          if (cafeName != null)
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('Managing'),
              subtitle: Text(cafeName),
            ),
          if (!user.isVendor)
            ListTile(
              leading: const Icon(Icons.cloud_upload_outlined),
              title: const Text('Orders waiting to sync'),
              trailing: Text('$pending', style: AppTheme.serif(fontSize: 20)),
            ),
          ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: const Text('Server address'),
            subtitle: Text(serverUrl),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _editServerUrl(context, ref),
          ),
          const Divider(height: 24),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppColors.terracotta),
            title: Text(
              user.isGuest ? 'Leave guest mode' : 'Sign out',
              style: const TextStyle(color: AppColors.terracotta, fontWeight: FontWeight.w600),
            ),
            onTap: () => _signOut(context, ref, pending > 0),
          ),
        ],
      ),
    );
  }
}
