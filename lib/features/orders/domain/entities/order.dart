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

/// What the server did with one queued order during a sync.
enum SyncOutcome {
  created,
  updated,
  cancelled,
  discarded,
  conflict,
  rejected;

  static SyncOutcome fromApi(String? value) =>
      SyncOutcome.values.firstWhere((o) => o.name == value, orElse: () => SyncOutcome.rejected);
}

class SyncSummary {
  const SyncSummary({this.synced = 0, this.conflicts = 0, this.rejected = 0});

  final int synced;
  final int conflicts;
  final int rejected;

  bool get isEmpty => synced == 0 && conflicts == 0 && rejected == 0;

  String describe() {
    if (isEmpty) return 'All orders are already synced.';
    final parts = [
      if (synced > 0) 'Synced $synced order${synced == 1 ? '' : 's'}',
      if (conflicts > 0)
        '$conflicts already being prepared — kept the cafe\'s version',
      if (rejected > 0) '$rejected could not be accepted',
    ];
    return '${parts.join('. ')}.';
  }
}

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
    OrderStatus.pending => 'Pending',
    OrderStatus.preparing => 'Preparing',
    OrderStatus.ready => 'Ready',
    OrderStatus.completed => 'Completed',
    OrderStatus.cancelled => 'Cancelled',
  };

  /// Customers may edit or cancel only before the cafe starts preparing.
  bool get isEditable => this == OrderStatus.pending;

  OrderStatus? get nextVendorStatus => switch (this) {
    OrderStatus.pending => OrderStatus.preparing,
    OrderStatus.preparing => OrderStatus.ready,
    OrderStatus.ready => OrderStatus.completed,
    _ => null,
  };
}
