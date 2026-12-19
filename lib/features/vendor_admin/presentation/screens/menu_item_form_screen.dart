import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/fort_brand.dart';
import '../../../../core/widgets/fort_feedback.dart';
import '../../../../core/widgets/fort_form_controls.dart';
import '../../domain/entities/vendor_menu_item.dart';
import '../providers/vendor_admin_provider.dart';

const Map<String, String> menuCategories = {
  'coffee': 'Coffee',
  'beverage': 'Beverage',
  'food': 'Food',
  'pastry': 'Pastry',
};

/// Create (item == null) or edit a menu item with full validation.
class MenuItemFormScreen extends ConsumerStatefulWidget {
  const MenuItemFormScreen({super.key, this.item});

  final VendorMenuItem? item;

  @override
  ConsumerState<MenuItemFormScreen> createState() => _MenuItemFormScreenState();
}

class _MenuItemFormScreenState extends ConsumerState<MenuItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.item?.name);
  late final _descriptionController = TextEditingController(text: widget.item?.description);
  late final _priceController = TextEditingController(
    text: widget.item == null ? '' : widget.item!.priceLkr.toStringAsFixed(0),
  );
  late VendorMenuItem _draft =
      widget.item ?? const VendorMenuItem(id: 0, name: '', description: '', priceLkr: 0);
  bool _isSaving = false;

  bool get _isEditing => widget.item != null;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);
    final item = _draft.copyWith(
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      priceLkr: double.parse(_priceController.text.trim().replaceAll(',', '')),
    );
    final error = await ref.read(vendorAdminProvider.notifier).saveItem(item);
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (error != null) {
      showFortSnackBar(context, error, isError: true);
      return;
    }
    showFortSnackBar(context, _isEditing ? 'Saved "${item.name}".' : 'Added "${item.name}" to your menu.');
    Navigator.of(context).pop();
  }

  Widget _flag(String label, bool value, VendorMenuItem Function(bool) apply) {
    return FilterChip(
      label: Text(label),
      selected: value,
      onSelected: (selected) => setState(() => _draft = apply(selected)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: FortAppBar(title: _isEditing ? 'Edit Menu Item' : 'New Menu Item'),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            FortTextField(
              label: 'Item Name',
              controller: _nameController,
              hint: 'e.g. Ceylon Spiced Latte',
              icon: Icons.local_cafe_outlined,
              validator: (v) => Validators.requiredText(v, 'Item name', min: 2, max: 100),
            ),
            const SizedBox(height: 16),
            FortTextField(
              label: 'Description',
              controller: _descriptionController,
              hint: 'What makes it special?',
              icon: Icons.notes_rounded,
              maxLines: 3,
              validator: (v) => Validators.optionalText(v, 'Description', max: 300),
            ),
            const SizedBox(height: 16),
            FortTextField(
              label: 'Price (LKR)',
              controller: _priceController,
              hint: '950',
              icon: Icons.payments_outlined,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: Validators.priceLkr,
            ),
            const SizedBox(height: 16),
            Text('Category', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final entry in menuCategories.entries)
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: _draft.category == entry.key,
                    onSelected: (_) => setState(() => _draft = _draft.copyWith(category: entry.key)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Dietary & sustainability tags',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _flag('Vegan', _draft.isVegan, (v) => _draft.copyWith(isVegan: v)),
                _flag('Vegetarian', _draft.isVegetarian, (v) => _draft.copyWith(isVegetarian: v)),
                _flag('Halal', _draft.isHalal, (v) => _draft.copyWith(isHalal: v)),
                _flag('Gluten-free', _draft.isGlutenFree, (v) => _draft.copyWith(isGlutenFree: v)),
                _flag('Organic', _draft.isOrganic, (v) => _draft.copyWith(isOrganic: v)),
                _flag('Plastic-free', _draft.isPlasticFree, (v) => _draft.copyWith(isPlasticFree: v)),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Available to order'),
              subtitle: const Text('Turn off when sold out for the day'),
              activeThumbColor: AppColors.onlineStatus,
              value: _draft.isInStock,
              onChanged: (v) => setState(() => _draft = _draft.copyWith(isInStock: v)),
            ),
            const SizedBox(height: 20),
            FortPrimaryButton(
              label: _isEditing ? 'Save Changes' : 'Add to Menu',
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
