import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/order.dart';
import '../providers/cart_and_order_provider.dart';
import '../widgets/offline_qr_ticket_widget.dart';
import 'cart_screen.dart';

class OrderHistoryScreen extends ConsumerWidget {
  const OrderHistoryScreen({super.key});

  Future<void> _handleManualSync(BuildContext context, WidgetRef ref) async {
    final (count, error) = await ref
        .read(orderHistoryProvider.notifier)
        .syncPendingOrders();
    if (!context.mounted) return;

    final message =
        error ??
        (count > 0
            ? 'Synced $count queued order${count == 1 ? '' : 's'}.'
            : 'All orders are already synced.');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error != null
            ? AppColors.terracotta
            : AppColors.onlineStatus,
      ),
    );
  }

  Future<void> _handleCancel(
    BuildContext context,
    WidgetRef ref,
    OrderEntity order,
  ) async {
    final error = await ref
        .read(orderHistoryProvider.notifier)
        .cancelOrder(order.orderUuid);
    if (!context.mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.terracotta),
      );
    }
  }

  void _showQrTicket(BuildContext context, OrderEntity order) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OfflineQrTicketWidget(order: order),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(orderHistoryProvider);
    final isSyncing = ref.watch(isSyncingOrdersProvider);
    final cart = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const CartScreen()));
        },
        backgroundColor: AppColors.primaryEspresso,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.shopping_bag_outlined),
        label: Text(
          cart.totalItems > 0 ? 'Cart (${cart.totalItems})' : 'Open Cart',
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Order History',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.espressoDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: isSyncing
                      ? null
                      : () => _handleManualSync(context, ref),
                  icon: isSyncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded, size: 18),
                  label: Text(isSyncing ? 'Syncing...' : 'Sync Queue'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ordersAsync.when(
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
                        Icons.error_outline_rounded,
                        size: 44,
                        color: AppColors.terracotta,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        error is Failure ? error.message : error.toString(),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () =>
                            ref.read(orderHistoryProvider.notifier).refresh(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (orders) {
                if (orders.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.receipt_long_rounded,
                            size: 48,
                            color: AppColors.mutedUmber,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No orders yet',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: AppColors.espressoDark,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Orders placed offline are saved to Hive and synced when connectivity returns.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.mutedUmber),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppColors.primaryEspresso,
                  onRefresh: () =>
                      ref.read(orderHistoryProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      return _OrderCard(
                        order: order,
                        onShowQr: () => _showQrTicket(context, order),
                        onCancel:
                            order.status == OrderStatus.cancelled ||
                                order.status == OrderStatus.completed
                            ? null
                            : () => _handleCancel(context, ref, order),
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

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.onShowQr,
    this.onCancel,
  });

  final OrderEntity order;
  final VoidCallback onShowQr;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final syncColor = order.isSynced
        ? AppColors.onlineStatus
        : const Color(0xFFD97706);
    final syncLabel = order.isSynced ? 'Synced' : 'Queued Offline';

    return Card(
      color: AppColors.warmCardSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.warmSandBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.cafeName,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.espressoDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: syncColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: syncColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    syncLabel,
                    style: textTheme.labelSmall?.copyWith(
                      color: syncColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${order.items.length} item${order.items.length == 1 ? '' : 's'} • LKR ${order.totalAmount.toStringAsFixed(0)} • ${order.status.name.toUpperCase()}',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.mutedUmber,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: onShowQr,
                  icon: const Icon(Icons.qr_code_rounded, size: 18),
                  label: const Text('QR Ticket'),
                ),
                const SizedBox(width: 8),
                if (onCancel != null)
                  TextButton.icon(
                    onPressed: onCancel,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.terracotta,
                    ),
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('Cancel'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
