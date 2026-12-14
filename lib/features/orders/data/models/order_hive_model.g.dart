// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_hive_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class OrderHiveModelAdapter extends TypeAdapter<OrderHiveModel> {
  @override
  final int typeId = 2;

  @override
  OrderHiveModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return OrderHiveModel(
      orderUuid: fields[0] as String,
      userId: fields[1] as String,
      cafeId: fields[2] as int,
      cafeName: fields[3] as String,
      itemsJson: fields[4] as String,
      totalAmount: fields[5] as double,
      status: fields[6] as String,
      isSynced: fields[7] as bool,
      createdAt: fields[8] as DateTime,
      tableNumber: fields[9] as String?,
      pickupNote: fields[10] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, OrderHiveModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.orderUuid)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.cafeId)
      ..writeByte(3)
      ..write(obj.cafeName)
      ..writeByte(4)
      ..write(obj.itemsJson)
      ..writeByte(5)
      ..write(obj.totalAmount)
      ..writeByte(6)
      ..write(obj.status)
      ..writeByte(7)
      ..write(obj.isSynced)
      ..writeByte(8)
      ..write(obj.createdAt)
      ..writeByte(9)
      ..write(obj.tableNumber)
      ..writeByte(10)
      ..write(obj.pickupNote);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderHiveModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
