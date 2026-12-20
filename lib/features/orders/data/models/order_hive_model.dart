import 'dart:convert';

import 'package:hive/hive.dart';

import '../../domain/entities/order.dart';

part 'order_hive_model.g.dart';

@HiveType(typeId: 2)
class OrderHiveModel extends HiveObject {
  OrderHiveModel({
    required this.orderUuid,
    required this.userId,
    required this.cafeId,
    required this.cafeName,
    required this.itemsJson,
    required this.totalAmount,
    required this.status,
    required this.isSynced,
    required this.createdAt,
    this.tableNumber,
    this.pickupNote,
  });

  @HiveField(0)
  final String orderUuid;

  @HiveField(1)
  final String userId;

  @HiveField(2)
  final int cafeId;

  @HiveField(3)
  final String cafeName;

  @HiveField(4)
  final String itemsJson;

  @HiveField(5)
  final double totalAmount;

  @HiveField(6)
  final String status;

  @HiveField(7)
  final bool isSynced;

  @HiveField(8)
  final DateTime createdAt;

  @HiveField(9)
  final String? tableNumber;

  @HiveField(10)
  final String? pickupNote;

  factory OrderHiveModel.fromEntity(OrderEntity entity) {
    final encodedItems = jsonEncode(entity.items.map(_itemToMap).toList());
    return OrderHiveModel(
      orderUuid: entity.orderUuid,
      userId: entity.userId,
      cafeId: entity.cafeId,
      cafeName: entity.cafeName,
      itemsJson: encodedItems,
      totalAmount: entity.totalAmount,
      status: entity.status.name,
      isSynced: entity.isSynced,
      createdAt: entity.createdAt,
      tableNumber: entity.tableNumber,
      pickupNote: entity.pickupNote,
    );
  }

  factory OrderHiveModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final encodedItems = rawItems is String
        ? rawItems
        : jsonEncode(rawItems is List ? rawItems : const []);

    return OrderHiveModel(
      orderUuid: (json['order_uuid'] ?? json['orderUuid'] ?? json['id'] ?? '')
          .toString(),
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      cafeId: (json['cafe_id'] ?? json['cafeId'] as num?)?.toInt() ?? 0,
      cafeName: (json['cafe_name'] ?? json['cafeName'] ?? '') as String,
      itemsJson: encodedItems,
      totalAmount:
          ((json['total_amount'] ?? json['totalAmount']) as num?)?.toDouble() ??
          0.0,
      status: (json['status'] as String?) ?? OrderStatus.pending.name,
      isSynced: (json['is_synced'] ?? json['isSynced']) as bool? ?? true,
      createdAt:
          DateTime.tryParse(
            (json['created_at'] ?? json['createdAt'] ?? '').toString(),
          ) ??
          DateTime.now(),
      tableNumber: (json['table_number'] ?? json['tableNumber']) as String?,
      pickupNote: (json['pickup_note'] ?? json['pickupNote']) as String?,
    );
  }

  Map<String, dynamic> toJson() {
    final decodedItems = jsonDecode(itemsJson);
    return {
      'order_uuid': orderUuid,
      'user_id': userId,
      'cafe_id': cafeId,
      'cafe_name': cafeName,
      'items': decodedItems is List ? decodedItems : const [],
      'total_amount': totalAmount,
      'status': status,
      'is_synced': isSynced,
      // UTC, because a hosted server does not share the phone's timezone.
      'created_at': createdAt.toUtc().toIso8601String(),
      'table_number': tableNumber,
      'pickup_note': pickupNote,
    };
  }

  OrderEntity toEntity() {
    final decoded = jsonDecode(itemsJson);
    final items = decoded is List
        ? decoded.whereType<Map<String, dynamic>>().map(_itemFromMap).toList()
        : const <OrderItemEntity>[];

    return OrderEntity(
      orderUuid: orderUuid,
      userId: userId,
      cafeId: cafeId,
      cafeName: cafeName,
      items: items,
      totalAmount: totalAmount,
      status: OrderStatus.values.firstWhere(
        (s) => s.name.toLowerCase() == status.toLowerCase(),
        orElse: () => OrderStatus.pending,
      ),
      isSynced: isSynced,
      createdAt: createdAt,
      tableNumber: tableNumber,
      pickupNote: pickupNote,
    );
  }

  static Map<String, dynamic> _itemToMap(OrderItemEntity item) {
    return {
      'menu_item_id': item.menuItemId,
      'name': item.name,
      'unit_price_lkr': item.unitPriceLkr,
      'quantity': item.quantity,
      'note': item.note,
    };
  }

  static OrderItemEntity _itemFromMap(Map<String, dynamic> map) {
    return OrderItemEntity(
      menuItemId:
          (map['menu_item_id'] ?? map['menuItemId'] as num?)?.toInt() ?? 0,
      name: (map['name'] as String?) ?? '',
      unitPriceLkr:
          ((map['unit_price_lkr'] ?? map['unitPriceLkr']) as num?)
              ?.toDouble() ??
          0.0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      note: map['note'] as String?,
    );
  }
}
