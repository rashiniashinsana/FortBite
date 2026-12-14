import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/order.dart';

class OfflineQrTicketWidget extends StatelessWidget {
  const OfflineQrTicketWidget({super.key, required this.order});

  final OrderEntity order;

  String _buildQrPayload() {
    return jsonEncode({
      'order_uuid': order.orderUuid,
      'cafe_id': order.cafeId,
      'cafe_name': order.cafeName,
      'total_lkr': order.totalAmount,
      'table': order.tableNumber,
      'items': order.items
          .map((item) => '${item.quantity}x ${item.name}')
          .toList(),
      'created_at': order.createdAt.toIso8601String(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.creamSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.warmSandBorder, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                color: AppColors.primaryEspresso,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Counter Offline Pass',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.espressoDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.accentGold.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  order.status.name.toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.espressoDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.warmSandBorder),
            ),
            child: QrImageView(
              data: _buildQrPayload(),
              version: QrVersions.auto,
              size: 180,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: AppColors.espressoDark,
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: AppColors.charcoalInk,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            order.cafeName,
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.espressoDark,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Ref: ${order.orderUuid.substring(0, order.orderUuid.length.clamp(0, 8)).toUpperCase()}',
            style: textTheme.labelMedium?.copyWith(
              color: AppColors.mutedUmber,
              letterSpacing: 1.0,
            ),
          ),
          const Divider(height: 20, color: AppColors.warmSandBorder),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${item.quantity}x ${item.name}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.charcoalInk,
                      ),
                    ),
                  ),
                  Text(
                    'LKR ${item.subtotal.toStringAsFixed(0)}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.mutedUmber,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.tableNumber != null && order.tableNumber!.isNotEmpty
                    ? 'Table ${order.tableNumber}'
                    : 'Counter Pickup',
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.terracotta,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Total: LKR ${order.totalAmount.toStringAsFixed(0)}',
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.primaryEspresso,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
