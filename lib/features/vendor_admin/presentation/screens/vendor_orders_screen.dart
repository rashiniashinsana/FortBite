import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/widgets/fort_brand.dart';
import '../../../../core/widgets/fort_feedback.dart';
import '../../../orders/domain/entities/order.dart';
import '../../../orders/presentation/screens/order_history_screen.dart';
import '../providers/vendor_admin_provider.dart';

/// Incoming orders for the vendor's cafe, moved through pending → completed.
class VendorOrdersScreen extends ConsumerStatefulWidget {
  const VendorOrdersScreen({super.key});

  @override
  ConsumerState<VendorOrdersScreen> createState() => _VendorOrdersScreenState();
}

class _VendorOrdersScreenState extends ConsumerState<VendorOrdersScreen> {
  bool _activeOnly = true;

  Future<void> _advance(OrderEntity order) async {
    final error = await ref.read(vendorOrdersProvider.notifier).advance(order);
    if (!mounted) return;
    showFortSnackBar(
      context,
      error ?? 'Marked as ${order.status.nextVendorStatus?.label.toLowerCase()}.',
      isError: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(vendorOrdersProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FortHeading(
                title: 'Incoming Orders',
                subtitle: 'Move each order along as your team prepares it',
              ),
              const SizedBox(height: 10),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Active')),
                  ButtonSegment(value: false, label: Text('All')),
                ],
                selected: {_activeOnly},
                onSelectionChanged: (s) => setState(() => _activeOnly = s.first),
              ),
            ],
          ),
        ),
        Expanded(
          child: ordersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => FortStateView(
              icon: Icons.receipt_long_outlined,
              title: 'Orders unavailable',
              message: error is Failure ? error.message : error.toString(),
              actionLabel: 'Retry',
              onAction: () => ref.read(vendorOrdersProvider.notifier).refresh(),
              isError: true,
            ),
            data: (orders) {
              final visible = _activeOnly
                  ? orders.where((o) => o.status.nextVendorStatus != null).toList()
                  : orders;
              if (visible.isEmpty) {
                return FortStateView(
                  icon: Icons.coffee_maker_outlined,
                  title: 'No orders right now',
                  message: 'New orders appear here as customers sync them. Pull to refresh.',
                  actionLabel: 'Refresh',
                  onAction: () => ref.read(vendorOrdersProvider.notifier).refresh(),
                );
              }
              return RefreshIndicator(
                onRefresh: () => ref.read(vendorOrdersProvider.notifier).refresh(),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final order = visible[index];
                    final next = order.status.nextVendorStatus;
                    return OrderCard(
                      order: order,
                      footer: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (order.pickupNote != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text('Note: ${order.pickupNote}'),
                            ),
                          if (next != null)
                            FilledButton.icon(
                              onPressed: () => _advance(order),
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: Text('Mark ${next.label.toLowerCase()}'),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
