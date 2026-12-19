import '../../domain/entities/vendor_menu_item.dart';

class VendorMenuItemModel {
  const VendorMenuItemModel(this.entity);

  final VendorMenuItem entity;

  static bool _flag(Map<String, dynamic> json, String key, {bool fallback = false}) {
    final value = json[key];
    if (value is bool) return value;
    if (value is num) return value != 0;
    return fallback;
  }

  factory VendorMenuItemModel.fromJson(Map<String, dynamic> json) {
    return VendorMenuItemModel(
      VendorMenuItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        priceLkr: (json['price_lkr'] as num?)?.toDouble() ?? 0,
        category: (json['category'] as String?) ?? 'coffee',
        isInStock: _flag(json, 'is_in_stock', fallback: true),
        isVegan: _flag(json, 'is_vegan'),
        isVegetarian: _flag(json, 'is_vegetarian'),
        isHalal: _flag(json, 'is_halal'),
        isGlutenFree: _flag(json, 'is_gluten_free'),
        isOrganic: _flag(json, 'is_organic'),
        isPlasticFree: _flag(json, 'is_plastic_free'),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': entity.id,
    'name': entity.name,
    'description': entity.description,
    'price_lkr': entity.priceLkr,
    'category': entity.category,
    'is_in_stock': entity.isInStock,
    'is_vegan': entity.isVegan,
    'is_vegetarian': entity.isVegetarian,
    'is_halal': entity.isHalal,
    'is_gluten_free': entity.isGlutenFree,
    'is_organic': entity.isOrganic,
    'is_plastic_free': entity.isPlasticFree,
  };
}
