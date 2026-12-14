import '../../domain/entities/vendor_menu_item.dart';

class VendorMenuItemModel {
  const VendorMenuItemModel({
    required this.id,
    required this.name,
    required this.description,
    required this.priceLkr,
    this.category = 'coffee',
    this.isInStock = true,
    this.isVegan = false,
    this.isHalal = false,
    this.isOrganic = false,
    this.isPlasticFree = false,
  });

  final int id;
  final String name;
  final String description;
  final double priceLkr;
  final String category;
  final bool isInStock;
  final bool isVegan;
  final bool isHalal;
  final bool isOrganic;
  final bool isPlasticFree;

  factory VendorMenuItemModel.fromJson(Map<String, dynamic> json) {
    return VendorMenuItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      priceLkr:
          ((json['price_lkr'] ?? json['priceLkr']) as num?)?.toDouble() ?? 0.0,
      category: (json['category'] as String?) ?? 'coffee',
      isInStock: (json['is_in_stock'] ?? json['isInStock']) as bool? ?? true,
      isVegan: (json['is_vegan'] ?? json['isVegan']) as bool? ?? false,
      isHalal: (json['is_halal'] ?? json['isHalal']) as bool? ?? false,
      isOrganic: (json['is_organic'] ?? json['isOrganic']) as bool? ?? false,
      isPlasticFree:
          (json['is_plastic_free'] ?? json['isPlasticFree']) as bool? ?? false,
    );
  }

  factory VendorMenuItemModel.fromEntity(VendorMenuItem entity) {
    return VendorMenuItemModel(
      id: entity.id,
      name: entity.name,
      description: entity.description,
      priceLkr: entity.priceLkr,
      category: entity.category,
      isInStock: entity.isInStock,
      isVegan: entity.isVegan,
      isHalal: entity.isHalal,
      isOrganic: entity.isOrganic,
      isPlasticFree: entity.isPlasticFree,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price_lkr': priceLkr,
      'category': category,
      'is_in_stock': isInStock,
      'is_vegan': isVegan,
      'is_halal': isHalal,
      'is_organic': isOrganic,
      'is_plastic_free': isPlasticFree,
    };
  }

  VendorMenuItem toEntity() {
    return VendorMenuItem(
      id: id,
      name: name,
      description: description,
      priceLkr: priceLkr,
      category: category,
      isInStock: isInStock,
      isVegan: isVegan,
      isHalal: isHalal,
      isOrganic: isOrganic,
      isPlasticFree: isPlasticFree,
    );
  }
}
