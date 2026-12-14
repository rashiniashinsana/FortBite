import 'dart:convert';

import 'package:hive/hive.dart';

import '../../domain/entities/cafe.dart';
import '../../domain/entities/menu_item.dart';
import 'cafe_model.dart';

part 'cafe_hive_model.g.dart';

@HiveType(typeId: 1)
class CafeHiveModel extends HiveObject {
  CafeHiveModel({
    required this.id,
    required this.name,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.imageUrl,
    required this.hasWifi,
    required this.hasAc,
    required this.hasOutdoorSeating,
    required this.isVegan,
    required this.isVegetarian,
    required this.isHalal,
    required this.isGlutenFree,
    required this.menuItemsJson,
  });

  @HiveField(0)
  final int id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String description;

  @HiveField(3)
  final String address;

  @HiveField(4)
  final double latitude;

  @HiveField(5)
  final double longitude;

  @HiveField(6)
  final String imageUrl;

  @HiveField(7)
  final bool hasWifi;

  @HiveField(8)
  final bool hasAc;

  @HiveField(9)
  final bool hasOutdoorSeating;

  @HiveField(10)
  final bool isVegan;

  @HiveField(11)
  final bool isVegetarian;

  @HiveField(12)
  final bool isHalal;

  @HiveField(13)
  final bool isGlutenFree;

  @HiveField(14)
  final String menuItemsJson;

  factory CafeHiveModel.fromEntity(Cafe cafe) {
    final encodedMenu = jsonEncode(
      cafe.menuItems
          .map((item) => MenuItemModel.fromEntity(item).toJson())
          .toList(),
    );
    return CafeHiveModel(
      id: cafe.id,
      name: cafe.name,
      description: cafe.description,
      address: cafe.address,
      latitude: cafe.latitude,
      longitude: cafe.longitude,
      imageUrl: cafe.imageUrl,
      hasWifi: cafe.hasWifi,
      hasAc: cafe.hasAc,
      hasOutdoorSeating: cafe.hasOutdoorSeating,
      isVegan: cafe.dietaryBadges.isVegan,
      isVegetarian: cafe.dietaryBadges.isVegetarian,
      isHalal: cafe.dietaryBadges.isHalal,
      isGlutenFree: cafe.dietaryBadges.isGlutenFree,
      menuItemsJson: encodedMenu,
    );
  }

  factory CafeHiveModel.fromModel(CafeModel model) {
    return CafeHiveModel.fromEntity(model.toEntity());
  }

  Cafe toEntity() {
    final decoded = jsonDecode(menuItemsJson);
    final items = decoded is List
        ? decoded
              .whereType<Map<String, dynamic>>()
              .map((raw) => MenuItemModel.fromJson(raw).toEntity())
              .toList()
        : const <MenuItem>[];

    return Cafe(
      id: id,
      name: name,
      description: description,
      address: address,
      latitude: latitude,
      longitude: longitude,
      imageUrl: imageUrl,
      hasWifi: hasWifi,
      hasAc: hasAc,
      hasOutdoorSeating: hasOutdoorSeating,
      dietaryBadges: DietaryBadges(
        isVegan: isVegan,
        isVegetarian: isVegetarian,
        isHalal: isHalal,
        isGlutenFree: isGlutenFree,
      ),
      menuItems: items,
    );
  }
}
