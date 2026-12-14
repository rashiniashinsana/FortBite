import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/vendor_menu_item.dart';
import '../providers/vendor_admin_provider.dart';

class VendorDashboardScreen extends ConsumerWidget {
  const VendorDashboardScreen({super.key});

  Future<void> _openCreateDialog(BuildContext context, WidgetRef ref) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    var category = 'coffee';
    var isVegan = false;
    var isHalal = false;
    var isOrganic = false;
    var isPlasticFree = false;

    final created = await showDialog<VendorMenuItem>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.creamSurface,
          title: const Text('New Menu Item'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Item Name *'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter an item name.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Description'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Price (LKR) *',
                    ),
                    validator: (v) {
                      final parsed = double.tryParse(v?.trim() ?? '');
                      if (parsed == null || parsed <= 0) {
                        return 'Enter a valid price above 0.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: const [
                      DropdownMenuItem(value: 'coffee', child: Text('Coffee')),
                      DropdownMenuItem(value: 'food', child: Text('Food')),
                      DropdownMenuItem(value: 'pastry', child: Text('Pastry')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      FilterChip(
                        label: const Text('Vegan'),
                        selected: isVegan,
                        onSelected: (v) => setDialogState(() => isVegan = v),
                      ),
                      FilterChip(
                        label: const Text('Halal'),
                        selected: isHalal,
                        onSelected: (v) => setDialogState(() => isHalal = v),
                      ),
                      FilterChip(
                        label: const Text('Organic'),
                        selected: isOrganic,
                        onSelected: (v) => setDialogState(() => isOrganic = v),
                      ),
                      FilterChip(
                        label: const Text('Plastic-Free'),
                        selected: isPlasticFree,
                        onSelected: (v) =>
                            setDialogState(() => isPlasticFree = v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                Navigator.of(dialogContext).pop(
                  VendorMenuItem(
                    id: DateTime.now().millisecondsSinceEpoch,
                    name: nameCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    priceLkr: double.parse(priceCtrl.text.trim()),
                    category: category,
                    isVegan: isVegan,
                    isHalal: isHalal,
                    isOrganic: isOrganic,
                    isPlasticFree: isPlasticFree,
                  ),
                );
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    descCtrl.dispose();
    priceCtrl.dispose();

    if (created == null || !context.mounted) return;
    final error = await ref
        .read(vendorAdminProvider.notifier)
        .createItem(created);
    if (!context.mounted) return;
    _showResultSnackBar(
      context,
      error ?? 'Created "${created.name}".',
      isError: error != null,
    );
  }

  Future<void> _openEditPriceDialog(
    BuildContext context,
    WidgetRef ref,
    VendorMenuItem item,
  ) async {
    final formKey = GlobalKey<FormState>();
    final priceCtrl = TextEditingController(
      text: item.priceLkr.toStringAsFixed(0),
    );

    final newPrice = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.creamSurface,
        title: Text('Update Price: ${item.name}'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: priceCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'New Price (LKR)'),
            validator: (v) {
              final parsed = double.tryParse(v?.trim() ?? '');
              if (parsed == null || parsed <= 0) {
                return 'Enter a valid price above 0.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              Navigator.of(dialogContext)
                  .pop(double.parse(priceCtrl.text.trim()));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    priceCtrl.dispose();
    if (newPrice == null || !context.mounted) return;
    final error = await ref
        .read(vendorAdminProvider.notifier)
        .updateItem(item.copyWith(priceLkr: newPrice));
    if (!context.mounted) return;
    _showResultSnackBar(
      context,
      error ?? 'Updated price for "${item.name}".',
      isError: error != null,
    );
  }

  void _showResultSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? AppColors.terracotta
            : AppColors.onlineStatus,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuAsync = ref.watch(vendorAdminProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateDialog(context, ref),
        backgroundColor: AppColors.primaryEspresso,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Item'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Vendor Menu Portal',
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.espressoDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      ref.read(vendorAdminProvider.notifier).refresh(),
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: AppColors.primaryEspresso,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: menuAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primaryEspresso,
                ),
              ),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.store_mall_directory_outlined,
                        size: 46,
                        color: AppColors.terracotta,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        error is Failure ? error.message : error.toString(),
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.mutedUmber,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: () =>
                            ref.read(vendorAdminProvider.notifier).refresh(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      'No menu items yet. Tap "Add Item" to create one.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedUmber,
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppColors.primaryEspresso,
                  onRefresh: () =>
                      ref.read(vendorAdminProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final badges = <String>[
                        if (item.isVegan) 'Vegan',
                        if (item.isHalal) 'Halal',
                        if (item.isOrganic) 'Organic',
                        if (item.isPlasticFree) 'Plastic-Free',
                      ];

                      return Card(
                        color: AppColors.warmCardSurface,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(
                            color: AppColors.warmSandBorder,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.name,
                                      style: textTheme.titleMedium?.copyWith(
                                        color: AppColors.espressoDark,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'LKR ${item.priceLkr.toStringAsFixed(0)}',
                                    style: textTheme.titleSmall?.copyWith(
                                      color: AppColors.primaryEspresso,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              if (item.description.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  item.description,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.mutedUmber,
                                  ),
                                ),
                              ],
                              if (badges.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: badges
                                      .map(
                                        (b) => Chip(
                                          label: Text(b),
                                          visualDensity: VisualDensity.compact,
                                          backgroundColor: AppColors.accentGold
                                              .withValues(alpha: 0.16),
                                          side: BorderSide.none,
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                              const Divider(
                                height: 18,
                                color: AppColors.warmSandBorder,
                              ),
                              Row(
                                children: [
                                  Switch(
                                    value: item.isInStock,
                                    activeThumbColor: AppColors.onlineStatus,
                                    onChanged: (_) async {
                                      final err = await ref
                                          .read(vendorAdminProvider.notifier)
                                          .toggleStock(item);
                                      if (!context.mounted) return;
                                      if (err != null) {
                                        _showResultSnackBar(
                                          context,
                                          err,
                                          isError: true,
                                        );
                                      }
                                    },
                                  ),
                                  Text(
                                    item.isInStock
                                        ? 'In Stock'
                                        : 'Out of Stock',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: item.isInStock
                                          ? AppColors.onlineStatus
                                          : AppColors.terracotta,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'Edit Price',
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      color: AppColors.primaryEspresso,
                                    ),
                                    onPressed: () => _openEditPriceDialog(
                                      context,
                                      ref,
                                      item,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete Item',
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.terracotta,
                                    ),
                                    onPressed: () async {
                                      final err = await ref
                                          .read(vendorAdminProvider.notifier)
                                          .deleteItem(item.id);
                                      if (!context.mounted) return;
                                      _showResultSnackBar(
                                        context,
                                        err ?? 'Deleted "${item.name}".',
                                        isError: err != null,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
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
