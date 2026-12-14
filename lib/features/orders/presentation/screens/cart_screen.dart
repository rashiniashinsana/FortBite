import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../providers/cart_and_order_provider.dart';
import '../widgets/offline_qr_ticket_widget.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tableController = TextEditingController();
  final _noteController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _tableController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    final placedOrder = await ref
        .read(orderHistoryProvider.notifier)
        .placeOrder(
          tableNumber: _tableController.text,
          pickupNote: _noteController.text,
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (placedOrder == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not place order. Please try again.'),
          backgroundColor: AppColors.terracotta,
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OfflineQrTicketWidget(order: placedOrder),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );

    if (mounted) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Your FortBite Cart')),
      body: cart.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 52,
                      color: AppColors.mutedUmber,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Your cart is empty',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.espressoDark,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Select artisan coffee or pastries from the Galle Fort directory.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedUmber,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (cart.cafeName != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        cart.cafeName!,
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.espressoDark,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ...cart.items.map(
                    (item) => Card(
                      color: AppColors.warmCardSurface,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.warmSandBorder),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: textTheme.titleSmall?.copyWith(
                                      color: AppColors.charcoalInk,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'LKR ${item.unitPriceLkr.toStringAsFixed(0)} each',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.mutedUmber,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              color: AppColors.primaryEspresso,
                              onPressed: () => ref
                                  .read(cartProvider.notifier)
                                  .updateQuantity(
                                    item.menuItemId,
                                    item.quantity - 1,
                                  ),
                            ),
                            Text(
                              '${item.quantity}',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              color: AppColors.primaryEspresso,
                              onPressed: () => ref
                                  .read(cartProvider.notifier)
                                  .updateQuantity(
                                    item.menuItemId,
                                    item.quantity + 1,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _tableController,
                    decoration: InputDecoration(
                      labelText: 'Table Number or Courtyard Spot *',
                      hintText: 'e.g. Verandah 4 or Counter Pickup',
                      filled: true,
                      fillColor: AppColors.creamSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a table number or "Counter Pickup".';
                      }
                      if (value.trim().length > 40) {
                        return 'Keep table/spot under 40 characters.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _noteController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Pickup or Brew Note (Optional)',
                      hintText: 'e.g. Oat milk, extra cinnamon, light ice',
                      filled: true,
                      fillColor: AppColors.creamSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value != null && value.length > 140) {
                        return 'Note must be 140 characters or fewer.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.mutedUmber,
                        ),
                      ),
                      Text(
                        'LKR ${cart.totalAmount.toStringAsFixed(0)}',
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.espressoDark,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _isSubmitting ? null : _submitOrder,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: AppColors.primaryEspresso,
                    ),
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.offline_pin_rounded),
                    label: Text(
                      _isSubmitting
                          ? 'Saving Order...'
                          : 'Place Offline-Ready Order',
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
