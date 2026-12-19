import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/fort_brand.dart';
import '../../../../core/widgets/fort_feedback.dart';
import '../../../../core/widgets/fort_form_controls.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../domain/entities/order.dart';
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
    final (order, error) = await ref
        .read(orderHistoryProvider.notifier)
        .placeOrder(tableNumber: _tableController.text, pickupNote: _noteController.text);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (order == null) {
      showFortSnackBar(context, error ?? 'Could not place order.', isError: true);
      return;
    }
    await showOrderTicket(context, order, actionLabel: 'Done');
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final isOnline = ref.watch(connectivityStatusProvider).value ?? true;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const FortAppBar(title: 'Your Cart'),
      body: cart.isEmpty
          ? const FortStateView(
              icon: Icons.shopping_bag_outlined,
              title: 'Your cart is empty',
              message: 'Open a cafe from the directory and add coffee or pastries.',
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  FortHeading(title: cart.cafeName ?? '', subtitle: '${cart.totalItems} items'),
                  const SizedBox(height: 14),
                  for (final item in cart.items) ...[
                    _CartLine(
                      item: item,
                      onChanged: (q) =>
                          ref.read(cartProvider.notifier).updateQuantity(item.menuItemId, q),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 8),
                  FortTextField(
                    label: 'Table or Courtyard Spot',
                    controller: _tableController,
                    hint: 'e.g. Verandah 4 or Counter Pickup',
                    icon: Icons.table_restaurant_outlined,
                    validator: (v) => Validators.requiredText(
                      v,
                      'a table number or "Counter Pickup"',
                      max: 40,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FortTextField(
                    label: 'Pickup or Brew Note (optional)',
                    controller: _noteController,
                    hint: 'e.g. Oat milk, extra cinnamon, light ice',
                    icon: Icons.sticky_note_2_outlined,
                    maxLines: 2,
                    validator: (v) => Validators.optionalText(v, 'Note'),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Text('Total', style: textTheme.titleMedium?.copyWith(color: AppColors.mutedUmber)),
                      const Spacer(),
                      Text(formatLkr(cart.totalAmount), style: AppTheme.serif(fontSize: 24)),
                    ],
                  ),
                  if (!isOnline) ...[
                    const SizedBox(height: 12),
                    const _OfflineNotice(),
                  ],
                  const SizedBox(height: 18),
                  FortPrimaryButton(
                    label: isOnline ? 'Place Order' : 'Queue Order Offline',
                    icon: isOnline ? Icons.arrow_forward_rounded : Icons.offline_pin_rounded,
                    isLoading: _isSubmitting,
                    onPressed: _submitOrder,
                  ),
                ],
              ),
            ),
    );
  }
}

class _CartLine extends StatelessWidget {
  const _CartLine({required this.item, required this.onChanged});

  final OrderItemEntity item;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(
                    '${formatLkr(item.unitPriceLkr)} each',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.mutedUmber),
                  ),
                ],
              ),
            ),
            QuantityStepper(quantity: item.quantity, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.offlineBannerBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Icon(Icons.wifi_off_rounded, color: AppColors.offlineStatus),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'No signal inside the ramparts. Your order is saved on this phone, '
              'shown as a counter QR pass, and sent automatically once you are back online.',
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showOrderTicket(
  BuildContext context,
  OrderEntity order, {
  String actionLabel = 'Close',
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OfflineQrTicketWidget(order: order),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    ),
  );
}
