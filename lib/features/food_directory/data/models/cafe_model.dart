import '../../domain/entities/cafe.dart';
import '../../domain/entities/menu_item.dart';

class DietaryBadgesModel {
  const DietaryBadgesModel({
    this.isVegan = false,
    this.isVegetarian = false,
    this.isHalal = false,
    this.isGlutenFree = false,
  });

  final bool isVegan;
  final bool isVegetarian;
  final bool isHalal;
  final bool isGlutenFree;

  factory DietaryBadgesModel.fromJson(Map<String, dynamic> json) {
    return DietaryBadgesModel(
      isVegan: _readBool(json, 'is_vegan', 'isVegan'),
      isVegetarian: _readBool(json, 'is_vegetarian', 'isVegetarian'),
      isHalal: _readBool(json, 'is_halal', 'isHalal'),
      isGlutenFree: _readBool(json, 'is_gluten_free', 'isGlutenFree'),
    );
  }

  factory DietaryBadgesModel.fromEntity(DietaryBadges entity) {
    return DietaryBadgesModel(
      isVegan: entity.isVegan,
      isVegetarian: entity.isVegetarian,
      isHalal: entity.isHalal,
      isGlutenFree: entity.isGlutenFree,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'is_vegan': isVegan,
      'is_vegetarian': isVegetarian,
      'is_halal': isHalal,
      'is_gluten_free': isGlutenFree,
    };
  }

  DietaryBadges toEntity() {
    return DietaryBadges(
      isVegan: isVegan,
      isVegetarian: isVegetarian,
      isHalal: isHalal,
      isGlutenFree: isGlutenFree,
    );
  }
}

class MenuItemModel {
  const MenuItemModel({
    required this.id,
    required this.cafeId,
    required this.name,
    required this.description,
    required this.priceLkr,
    required this.category,
    this.imageUrl,
    this.isAvailable = true,
    this.dietaryBadges = const DietaryBadgesModel(),
  });

  final int id;
  final int cafeId;
  final String name;
  final String description;
  final double priceLkr;
  final String category;
  final String? imageUrl;
  final bool isAvailable;
  final DietaryBadgesModel dietaryBadges;

  factory MenuItemModel.fromJson(Map<String, dynamic> json) {
    final badgesRaw = json['dietary_badges'] ?? json['dietaryBadges'];
    return MenuItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      cafeId: (json['cafe_id'] ?? json['cafeId'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      priceLkr:
          ((json['price_lkr'] ?? json['priceLkr']) as num?)?.toDouble() ?? 0.0,
      category: (json['category'] as String?) ?? 'coffee',
      imageUrl: (json['image_url'] ?? json['imageUrl']) as String?,
      isAvailable: _readBool(
        json,
        'is_available',
        'isAvailable',
        fallback: true,
      ),
      dietaryBadges: badgesRaw is Map<String, dynamic>
          ? DietaryBadgesModel.fromJson(badgesRaw)
          : DietaryBadgesModel.fromJson(json),
    );
  }

  factory MenuItemModel.fromEntity(MenuItem entity) {
    return MenuItemModel(
      id: entity.id,
      cafeId: entity.cafeId,
      name: entity.name,
      description: entity.description,
      priceLkr: entity.priceLkr,
      category: entity.category.name,
      imageUrl: entity.imageUrl,
      isAvailable: entity.isAvailable,
      dietaryBadges: DietaryBadgesModel.fromEntity(entity.dietaryBadges),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'cafe_id': cafeId,
      'name': name,
      'description': description,
      'price_lkr': priceLkr,
      'category': category,
      'image_url': imageUrl,
      'is_available': isAvailable,
      'dietary_badges': dietaryBadges.toJson(),
    };
  }

  MenuItem toEntity() {
    return MenuItem(
      id: id,
      cafeId: cafeId,
      name: name,
      description: description,
      priceLkr: priceLkr,
      category: _parseCategory(category),
      imageUrl: imageUrl,
      isAvailable: isAvailable,
      dietaryBadges: dietaryBadges.toEntity(),
    );
  }

  static MenuItemCategory _parseCategory(String raw) {
    return MenuItemCategory.values.firstWhere(
      (c) => c.name.toLowerCase() == raw.toLowerCase(),
      orElse: () => MenuItemCategory.coffee,
    );
  }
}

class CafeModel {
  const CafeModel({
    required this.id,
    required this.name,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.imageUrl,
    this.hasWifi = false,
    this.hasAc = false,
    this.hasOutdoorSeating = false,
    this.dietaryBadges = const DietaryBadgesModel(),
    this.menuItems = const [],
  });

  final int id;
  final String name;
  final String description;
  final String address;
  final double latitude;
  final double longitude;
  final String imageUrl;
  final bool hasWifi;
  final bool hasAc;
  final bool hasOutdoorSeating;
  final DietaryBadgesModel dietaryBadges;
  final List<MenuItemModel> menuItems;

  factory CafeModel.fromJson(Map<String, dynamic> json) {
    final badgesRaw = json['dietary_badges'] ?? json['dietaryBadges'];
    final itemsRaw = json['menu_items'] ?? json['menuItems'];

    return CafeModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      imageUrl: ((json['image_url'] ?? json['imageUrl']) as String?) ?? '',
      hasWifi: _readBool(json, 'has_wifi', 'hasWifi'),
      hasAc: _readBool(json, 'has_ac', 'hasAc'),
      hasOutdoorSeating: _readBool(
        json,
        'has_outdoor_seating',
        'hasOutdoorSeating',
      ),
      dietaryBadges: badgesRaw is Map<String, dynamic>
          ? DietaryBadgesModel.fromJson(badgesRaw)
          : DietaryBadgesModel.fromJson(json),
      menuItems: itemsRaw is List
          ? itemsRaw
                .whereType<Map<String, dynamic>>()
                .map(MenuItemModel.fromJson)
                .toList()
          : const [],
    );
  }

  factory CafeModel.fromEntity(Cafe entity) {
    return CafeModel(
      id: entity.id,
      name: entity.name,
      description: entity.description,
      address: entity.address,
      latitude: entity.latitude,
      longitude: entity.longitude,
      imageUrl: entity.imageUrl,
      hasWifi: entity.hasWifi,
      hasAc: entity.hasAc,
      hasOutdoorSeating: entity.hasOutdoorSeating,
      dietaryBadges: DietaryBadgesModel.fromEntity(entity.dietaryBadges),
      menuItems: entity.menuItems.map(MenuItemModel.fromEntity).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'image_url': imageUrl,
      'has_wifi': hasWifi,
      'has_ac': hasAc,
      'has_outdoor_seating': hasOutdoorSeating,
      'dietary_badges': dietaryBadges.toJson(),
      'menu_items': menuItems.map((item) => item.toJson()).toList(),
    };
  }

  Cafe toEntity() {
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
      dietaryBadges: dietaryBadges.toEntity(),
      menuItems: menuItems.map((item) => item.toEntity()).toList(),
    );
  }
}

bool _readBool(
  Map<String, dynamic> json,
  String snakeKey,
  String camelKey, {
  bool fallback = false,
}) {
  final value = json[snakeKey] ?? json[camelKey];
  if (value is bool) return value;
  if (value is num) return value != 0;
  return fallback;
}
