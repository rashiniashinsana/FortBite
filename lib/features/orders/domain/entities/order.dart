enum OrderStatus { pending, preparing, ready, completed, cancelled }

class OrderItemEntity {
  const OrderItemEntity({
    required this.menuItemId,
    required this.name,
    required this.unitPriceLkr,
    required this.quantity,
    this.note,
  });

  final int menuItemId;
  final String name;
  final double unitPriceLkr;
  final int quantity;
  final String? note;

  double get subtotal => unitPriceLkr * quantity;

  OrderItemEntity copyWith({
    int? menuItemId,
    String? name,
    double? unitPriceLkr,
    int? quantity,
    String? note,
  }) {
    return OrderItemEntity(
      menuItemId: menuItemId ?? this.menuItemId,
      name: name ?? this.name,
      unitPriceLkr: unitPriceLkr ?? this.unitPriceLkr,
      quantity: quantity ?? this.quantity,
      note: note ?? this.note,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OrderItemEntity &&
        other.menuItemId == menuItemId &&
        other.name == name &&
        other.unitPriceLkr == unitPriceLkr &&
        other.quantity == quantity &&
        other.note == note;
  }

  @override
  int get hashCode =>
      Object.hash(menuItemId, name, unitPriceLkr, quantity, note);
}

class OrderEntity {
  const OrderEntity({
    required this.orderUuid,
    required this.userId,
    required this.cafeId,
    required this.cafeName,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.isSynced,
    required this.createdAt,
    this.tableNumber,
    this.pickupNote,
  });

  final String orderUuid;
  final String userId;
  final int cafeId;
  final String cafeName;
  final List<OrderItemEntity> items;
  final double totalAmount;
  final OrderStatus status;
  final bool isSynced;
  final DateTime createdAt;
  final String? tableNumber;
  final String? pickupNote;

  OrderEntity copyWith({
    String? orderUuid,
    String? userId,
    int? cafeId,
    String? cafeName,
    List<OrderItemEntity>? items,
    double? totalAmount,
    OrderStatus? status,
    bool? isSynced,
    DateTime? createdAt,
    String? tableNumber,
    String? pickupNote,
  }) {
    return OrderEntity(
      orderUuid: orderUuid ?? this.orderUuid,
      userId: userId ?? this.userId,
      cafeId: cafeId ?? this.cafeId,
      cafeName: cafeName ?? this.cafeName,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      isSynced: isSynced ?? this.isSynced,
      createdAt: createdAt ?? this.createdAt,
      tableNumber: tableNumber ?? this.tableNumber,
      pickupNote: pickupNote ?? this.pickupNote,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OrderEntity &&
        other.orderUuid == orderUuid &&
        other.userId == userId &&
        other.cafeId == cafeId &&
        other.cafeName == cafeName &&
        other.totalAmount == totalAmount &&
        other.status == status &&
        other.isSynced == isSynced &&
        other.createdAt == createdAt &&
        other.tableNumber == tableNumber &&
        other.pickupNote == pickupNote;
  }

  @override
  int get hashCode => Object.hash(
    orderUuid,
    userId,
    cafeId,
    cafeName,
    totalAmount,
    status,
    isSynced,
    createdAt,
    tableNumber,
    pickupNote,
  );
}
