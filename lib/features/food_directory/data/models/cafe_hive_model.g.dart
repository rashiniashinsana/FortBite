// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cafe_hive_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CafeHiveModelAdapter extends TypeAdapter<CafeHiveModel> {
  @override
  final int typeId = 1;

  @override
  CafeHiveModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CafeHiveModel(
      id: fields[0] as int,
      name: fields[1] as String,
      description: fields[2] as String,
      address: fields[3] as String,
      latitude: fields[4] as double,
      longitude: fields[5] as double,
      imageUrl: fields[6] as String,
      hasWifi: fields[7] as bool,
      hasAc: fields[8] as bool,
      hasOutdoorSeating: fields[9] as bool,
      isVegan: fields[10] as bool,
      isVegetarian: fields[11] as bool,
      isHalal: fields[12] as bool,
      isGlutenFree: fields[13] as bool,
      menuItemsJson: fields[14] as String,
    );
  }

  @override
  void write(BinaryWriter writer, CafeHiveModel obj) {
    writer
      ..writeByte(15)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.address)
      ..writeByte(4)
      ..write(obj.latitude)
      ..writeByte(5)
      ..write(obj.longitude)
      ..writeByte(6)
      ..write(obj.imageUrl)
      ..writeByte(7)
      ..write(obj.hasWifi)
      ..writeByte(8)
      ..write(obj.hasAc)
      ..writeByte(9)
      ..write(obj.hasOutdoorSeating)
      ..writeByte(10)
      ..write(obj.isVegan)
      ..writeByte(11)
      ..write(obj.isVegetarian)
      ..writeByte(12)
      ..write(obj.isHalal)
      ..writeByte(13)
      ..write(obj.isGlutenFree)
      ..writeByte(14)
      ..write(obj.menuItemsJson);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CafeHiveModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
