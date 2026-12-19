import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/fort_brand.dart';
import '../../../../core/widgets/fort_feedback.dart';
import '../../../../core/widgets/fort_form_controls.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../domain/entities/order.dart';
import '../providers/cart_and_order_provider.dart';

/// Lets a customer change quantities, table and note while the order is still pending.
class EditOrderScreen extends ConsumerStatefulWidget {
  const EditOrderScreen({super.key, required this.order});

  final OrderEntity order;

  @override
  ConsumerState<EditOrderScreen> createState() => _EditOrderScreenState();
}

class _EditOrderScreenState extends ConsumerState<EditOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _tableController = TextEditingController(text: widget.order.tableNumber);
  late final _noteController = TextEditingController(text: widget.order.pickupNote);
  late final List<OrderItemEntity> _items = List.of(widget.order.items);
  bool _isSaving = false;

  @override
  void dispose() {
    _tableController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double get _total => _items.fold<double>(0, (sum, i) => sum + i.subtotal);

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_items.isEmpty) {
      showFortSnackBar(context, 'Keep at least one item, or cancel the order instead.', isError: true);
      return;
    }
    setState(() => _isSaving = true);
    final note = _noteController.text.trim();
    final error = await ref.read(orderHistoryProvider.notifier).updateOrder(
      order: widget.order,
      items: _items,
      tableNumber: _tableController.text.trim(),
      pickupNote: note.isEmpty ? null : note,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    showFortSnackBar(context, error ?? 'Order updated.', isError: error != null);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const FortAppBar(title: 'Edit Order'),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FortHeading(
              title: widget.order.cafeName,
              subtitle: 'You can edit until the cafe starts preparing it.',
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < _items.length; i++) ...[
              Card(
                child: ListTile(
                  title: Text(_items[i].name),
                  subtitle: Text('${formatLkr(_items[i].unitPriceLkr)} each'),
                  trailing: QuantityStepper(
                    quantity: _items[i].quantity,
                    onChanged: (q) => setState(() {
                      if (q <= 0) {
                        _items.removeAt(i);
                      } else {
                        _items[i] = _items[i].copyWith(quantity: q);
                      }
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'All items removed. Add one back or cancel the order from Your Orders.',
                  style: TextStyle(color: AppColors.terracotta),
                ),
              ),
            const SizedBox(height: 8),
            FortTextField(
              label: 'Table or Courtyard Spot',
              controller: _tableController,
              icon: Icons.table_restaurant_outlined,
              validator: (v) => Validators.requiredText(v, 'a table or "Counter Pickup"', max: 40),
            ),
            const SizedBox(height: 14),
            FortTextField(
              label: 'Pickup or Brew Note (optional)',
              controller: _noteController,
              icon: Icons.sticky_note_2_outlined,
              maxLines: 2,
              validator: (v) => Validators.optionalText(v, 'Note'),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text('New total'),
                const Spacer(),
                Text(formatLkr(_total), style: AppTheme.serif(fontSize: 22)),
              ],
            ),
            const SizedBox(height: 18),
            FortPrimaryButton(
              label: 'Save Changes',
              icon: Icons.check_rounded,
              isLoading: _isSaving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
