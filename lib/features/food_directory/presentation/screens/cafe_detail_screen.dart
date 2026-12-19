import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_status_banner.dart';
import '../../../../core/widgets/fort_feedback.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../../orders/domain/entities/order.dart';
import '../../../orders/presentation/providers/cart_and_order_provider.dart';
import '../../../orders/presentation/screens/cart_screen.dart';
import '../../domain/entities/cafe.dart';
import '../../domain/entities/menu_item.dart';
import '../providers/food_directory_provider.dart';
import '../widgets/cafe_card.dart';

class CafeDetailScreen extends ConsumerStatefulWidget {
  const CafeDetailScreen({super.key, required this.cafeId});

  final int cafeId;

  @override
  ConsumerState<CafeDetailScreen> createState() => _CafeDetailScreenState();
}

class _CafeDetailScreenState extends ConsumerState<CafeDetailScreen> {
  MenuItemCategory? _category;

  Future<void> _setQuantity(Cafe cafe, MenuItem item, int quantity) async {
    final cart = ref.read(cartProvider);
    final notifier = ref.read(cartProvider.notifier);

    if (cart.cafeId != null && cart.cafeId != cafe.id && !cart.isEmpty) {
      final replace = await confirmFortAction(
        context,
        title: 'Start a new order?',
        message:
            'Your cart has items from ${cart.cafeName}. Adding from ${cafe.name} will clear it.',
        confirmLabel: 'Start new',
      );
      if (!replace) return;
      notifier.clearCart();
    }

    final current = ref.read(cartProvider).quantityOf(item.id);
    if (current == 0) {
      notifier.addItem(
        cafeId: cafe.id,
        cafeName: cafe.name,
        item: OrderItemEntity(
          menuItemId: item.id,
          name: item.name,
          unitPriceLkr: item.priceLkr,
          quantity: quantity,
        ),
      );
    } else {
      notifier.updateQuantity(item.id, quantity);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cafeAsync = ref.watch(cafeByIdProvider(widget.cafeId));
    final cart = ref.watch(cartProvider);

    return Scaffold(
      body: cafeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => FortStateView(
          icon: Icons.cloud_off_rounded,
          title: 'Cafe unavailable',
          message: error.toString(),
          isError: true,
        ),
        data: (cafe) {
          if (cafe == null) {
            return const FortStateView(
              icon: Icons.storefront_outlined,
              title: 'Cafe not found',
              message: 'This cafe is no longer listed in the directory.',
            );
          }
          final categories = {
            for (final item in cafe.menuItems) item.category,
          }.toList()..sort((a, b) => a.index.compareTo(b.index));
          final visible = cafe.menuItems
              .where((i) => _category == null || i.category == _category)
              .toList();

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 220,
                title: Text(cafe.name),
                flexibleSpace: FlexibleSpaceBar(
                  background: _CafeHero(imageUrl: cafe.imageUrl),
                ),
              ),
              const SliverToBoxAdapter(child: CustomStatusBanner()),
              SliverToBoxAdapter(child: _CafeInfo(cafe: cafe)),
              if (categories.length > 1)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 52,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      children: [
                        _CategoryChip(
                          label: 'All',
                          selected: _category == null,
                          onTap: () => setState(() => _category = null),
                        ),
                        for (final c in categories)
                          _CategoryChip(
                            label: c.label,
                            selected: _category == c,
                            onTap: () => setState(() => _category = c),
                          ),
                      ],
                    ),
                  ),
                ),
              if (visible.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: FortStateView(
                    icon: Icons.menu_book_outlined,
                    title: 'Menu coming soon',
                    message: 'This cafe has not published its menu yet.',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                  sliver: SliverList.separated(
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = visible[index];
                      return MenuItemTile(
                        item: item,
                        quantity: cart.cafeId == cafe.id ? cart.quantityOf(item.id) : 0,
                        onQuantityChanged: (q) => _setQuantity(cafe, item, q),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: cart.isEmpty || cart.cafeId != widget.cafeId
          ? null
          : _CartBar(
              itemCount: cart.totalItems,
              total: cart.totalAmount,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CartScreen()),
              ),
            ),
    );
  }
}

extension MenuItemCategoryLabel on MenuItemCategory {
  String get label => switch (this) {
    MenuItemCategory.coffee => 'Coffee',
    MenuItemCategory.food => 'Food',
    MenuItemCategory.pastry => 'Pastry',
    MenuItemCategory.beverage => 'Beverages',
  };

  IconData get icon => switch (this) {
    MenuItemCategory.coffee => Icons.coffee_rounded,
    MenuItemCategory.food => Icons.ramen_dining_rounded,
    MenuItemCategory.pastry => Icons.bakery_dining_rounded,
    MenuItemCategory.beverage => Icons.local_drink_rounded,
  };
}

class _CafeHero extends StatelessWidget {
  const _CafeHero({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final fallback = Image.asset('assets/images/galle_fort_banner.png', fit: BoxFit.cover);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (imageUrl.isEmpty)
          fallback
        else
          CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            placeholder: (_, _) => fallback,
            errorWidget: (_, _, _) => fallback,
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x88000000), Color(0x00000000), Color(0x66000000)],
            ),
          ),
        ),
      ],
    );
  }
}

class _CafeInfo extends StatelessWidget {
  const _CafeInfo({required this.cafe});

  final Cafe cafe;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(cafe.name, style: AppTheme.serif(fontSize: 26)),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 16, color: AppColors.terracotta),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  cafe.address,
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.mutedUmber),
                ),
              ),
            ],
          ),
          if (cafe.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(cafe.description, style: textTheme.bodyMedium),
          ],
          const SizedBox(height: 12),
          CafeFeatureChips(cafe: cafe),
          const SizedBox(height: 18),
          Text('Menu', style: AppTheme.serif(fontSize: 21)),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        side: BorderSide(
          color: selected ? AppColors.accentGold : AppColors.warmSandBorder,
        ),
      ),
    );
  }
}

/// A menu row with dietary tags, price and the cart quantity stepper.
class MenuItemTile extends StatelessWidget {
  const MenuItemTile({
    super.key,
    required this.item,
    required this.quantity,
    required this.onQuantityChanged,
  });

  final MenuItem item;
  final int quantity;
  final ValueChanged<int> onQuantityChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final badges = item.dietaryBadges;
    final tags = [
      if (badges.isVegan) 'Vegan',
      if (badges.isVegetarian && !badges.isVegan) 'Vegetarian',
      if (badges.isHalal) 'Halal',
      if (badges.isGlutenFree) 'Gluten-free',
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(item.category.icon, color: AppColors.primaryEspresso),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.espressoDark,
                    ),
                  ),
                  if (item.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.description,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.mutedUmber),
                    ),
                  ],
                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      tags.join(' · '),
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.onlineStatus,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        formatLkr(item.priceLkr),
                        style: textTheme.titleSmall?.copyWith(
                          color: AppColors.primaryEspresso,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      if (item.isAvailable)
                        QuantityStepper(quantity: quantity, onChanged: onQuantityChanged)
                      else
                        const StatusPill(label: 'Sold out', color: AppColors.terracotta),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartBar extends StatelessWidget {
  const _CartBar({required this.itemCount, required this.total, required this.onTap});

  final int itemCount;
  final double total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: FilledButton(
        onPressed: onTap,
        child: Row(
          children: [
            const Icon(Icons.shopping_bag_outlined),
            const SizedBox(width: 10),
            Text('View cart · $itemCount item${itemCount == 1 ? '' : 's'}'),
            const Spacer(),
            Text(formatLkr(total)),
          ],
        ),
      ),
    );
  }
}
