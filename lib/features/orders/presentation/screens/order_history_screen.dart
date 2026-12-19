import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/fort_brand.dart';
import '../../../../core/widgets/fort_feedback.dart';
import '../../domain/entities/order.dart';
import '../providers/cart_and_order_provider.dart';
import 'cart_screen.dart';
import 'edit_order_screen.dart';

class OrderHistoryScreen extends ConsumerWidget {
  const OrderHistoryScreen({super.key});

  Future<void> _sync(BuildContext context, WidgetRef ref) async {
    final (message, isError) = await ref.read(orderHistoryProvider.notifier).syncPendingOrders();
    if (context.mounted) showFortSnackBar(context, message, isError: isError);
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref, OrderEntity order) async {
    final confirmed = await confirmFortAction(
      context,
      title: 'Cancel this order?',
      message: '${order.cafeName} · ${formatLkr(order.totalAmount)}. '
          'If you are offline the cancellation is queued and sent later.',
      confirmLabel: 'Cancel order',
      destructive: true,
    );
    if (!confirmed) return;
    final error = await ref.read(orderHistoryProvider.notifier).cancelOrder(order.orderUuid);
    if (context.mounted) {
      showFortSnackBar(context, error ?? 'Order cancelled.', isError: error != null);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(orderHistoryProvider);
    final isSyncing = ref.watch(isSyncingOrdersProvider);
    final cart = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: cart.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CartScreen()),
              ),
              icon: const Icon(Icons.shopping_bag_outlined),
              label: Text('Cart (${cart.totalItems})'),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                const Expanded(
                  child: FortHeading(
                    title: 'Your Orders',
                    subtitle: 'Queued offline orders sync automatically',
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Sync queued orders',
                  onPressed: isSyncing ? null : () => _sync(context, ref),
                  icon: isSyncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: ordersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => FortStateView(
                icon: Icons.error_outline_rounded,
                title: 'Orders unavailable',
                message: error is Failure ? error.message : error.toString(),
                actionLabel: 'Retry',
                onAction: () => ref.read(orderHistoryProvider.notifier).refresh(),
                isError: true,
              ),
              data: (orders) {
                if (orders.isEmpty) {
                  return const FortStateView(
                    icon: Icons.receipt_long_rounded,
                    title: 'No orders yet',
                    message: 'Pick a cafe in Discover. Orders placed with no signal are '
                        'saved on your phone and synced when you are back online.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.read(orderHistoryProvider.notifier).refresh(),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      final editable = order.status.isEditable;
                      return OrderCard(
                        order: order,
                        onShowQr: () => showOrderTicket(context, order),
                        onEdit: editable
                            ? () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => EditOrderScreen(order: order),
                                ),
                              )
                            : null,
                        onCancel: editable ? () => _cancel(context, ref, order) : null,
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

Color orderStatusColor(OrderStatus status) => switch (status) {
  OrderStatus.pending => AppColors.goldText,
  OrderStatus.preparing => AppColors.primaryEspresso,
  OrderStatus.ready => AppColors.onlineStatus,
  OrderStatus.completed => AppColors.mutedUmber,
  OrderStatus.cancelled => AppColors.terracotta,
};

class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    this.onShowQr,
    this.onEdit,
    this.onCancel,
    this.footer,
  });

  final OrderEntity order;
  final VoidCallback? onShowQr;
  final VoidCallback? onEdit;
  final VoidCallback? onCancel;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final created = order.createdAt.toLocal();
    final time =
        '${created.day}/${created.month} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(order.cafeName, style: AppTheme.serif(fontSize: 19))),
                StatusPill(label: order.status.label, color: orderStatusColor(order.status)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              order.items.map((i) => '${i.quantity}× ${i.name}').join(', '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  formatLkr(order.totalAmount),
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.primaryEspresso,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '· ${order.tableNumber ?? 'Counter'} · $time',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.mutedUmber),
                ),
                const Spacer(),
                order.isSynced
                    ? const StatusPill(
                        label: 'Synced',
                        color: AppColors.onlineStatus,
                        icon: Icons.cloud_done_outlined,
                      )
                    : const StatusPill(
                        label: 'Queued',
                        color: AppColors.queuedAmber,
                        icon: Icons.cloud_upload_outlined,
                      ),
              ],
            ),
            if (footer != null) ...[const Divider(height: 22), footer!],
            if (onShowQr != null || onEdit != null || onCancel != null) ...[
              const Divider(height: 22),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (onShowQr != null)
                    OutlinedButton.icon(
                      onPressed: onShowQr,
                      icon: const Icon(Icons.qr_code_rounded, size: 18),
                      label: const Text('Counter pass'),
                    ),
                  if (onEdit != null)
                    OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                  if (onCancel != null)
                    TextButton.icon(
                      onPressed: onCancel,
                      style: TextButton.styleFrom(foregroundColor: AppColors.terracotta),
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('Cancel'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
