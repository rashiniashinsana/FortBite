import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/fort_brand.dart';
import '../../../../core/widgets/fort_feedback.dart';
import '../../domain/entities/vendor_menu_item.dart';
import '../providers/vendor_admin_provider.dart';
import 'menu_item_form_screen.dart';

/// Vendor menu management: list, stock toggle, edit, delete, add.
class VendorDashboardScreen extends ConsumerWidget {
  const VendorDashboardScreen({super.key});

  void _openForm(BuildContext context, [VendorMenuItem? item]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => MenuItemFormScreen(item: item)),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, VendorMenuItem item) async {
    final confirmed = await confirmFortAction(
      context,
      title: 'Delete "${item.name}"?',
      message: 'It will be removed from your menu for all customers. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;
    final error = await ref.read(vendorAdminProvider.notifier).deleteItem(item.id);
    if (context.mounted) {
      showFortSnackBar(context, error ?? 'Deleted "${item.name}".', isError: error != null);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuAsync = ref.watch(vendorAdminProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Item'),
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: FortHeading(
              title: 'Your Menu',
              subtitle: 'Changes appear in the customer directory instantly',
            ),
          ),
          Expanded(
            child: menuAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => FortStateView(
                icon: Icons.store_mall_directory_outlined,
                title: 'Menu unavailable',
                message: error is Failure ? error.message : error.toString(),
                actionLabel: 'Retry',
                onAction: () => ref.read(vendorAdminProvider.notifier).refresh(),
                isError: true,
              ),
              data: (items) {
                if (items.isEmpty) {
                  return FortStateView(
                    icon: Icons.menu_book_outlined,
                    title: 'No menu items yet',
                    message: 'Add your first coffee, pastry or meal.',
                    actionLabel: 'Add Item',
                    onAction: () => _openForm(context),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.read(vendorAdminProvider.notifier).refresh(),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _VendorItemCard(
                        item: item,
                        onEdit: () => _openForm(context, item),
                        onDelete: () => _delete(context, ref, item),
                        onToggleStock: () async {
                          final error =
                              await ref.read(vendorAdminProvider.notifier).toggleStock(item);
                          if (error != null && context.mounted) {
                            showFortSnackBar(context, error, isError: true);
                          }
                        },
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _VendorItemCard extends StatelessWidget {
  const _VendorItemCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleStock,
  });

  final VendorMenuItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleStock;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(item.name, style: AppTheme.serif(fontSize: 18))),
                  Text(
                    formatLkr(item.priceLkr),
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.primaryEspresso,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [menuCategories[item.category] ?? item.category, ...item.badges].join(' · '),
                style: textTheme.labelMedium?.copyWith(color: AppColors.goldText),
              ),
              if (item.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(item.description, style: textTheme.bodySmall?.copyWith(color: AppColors.mutedUmber)),
              ],
              Row(
                children: [
                  Switch(
                    value: item.isInStock,
                    activeThumbColor: AppColors.onlineStatus,
                    onChanged: (_) => onToggleStock(),
                  ),
                  Text(
                    item.isInStock ? 'In stock' : 'Sold out',
                    style: textTheme.labelLarge?.copyWith(
                      color: item.isInStock ? AppColors.onlineStatus : AppColors.terracotta,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Edit item',
                    icon: const Icon(Icons.edit_outlined, color: AppColors.primaryEspresso),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    tooltip: 'Delete item',
                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.terracotta),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
