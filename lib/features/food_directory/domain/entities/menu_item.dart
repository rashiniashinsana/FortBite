class DietaryBadges {
  const DietaryBadges({
    this.isVegan = false,
    this.isVegetarian = false,
    this.isHalal = false,
    this.isGlutenFree = false,
  });

  final bool isVegan;
  final bool isVegetarian;
  final bool isHalal;
  final bool isGlutenFree;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DietaryBadges &&
        other.isVegan == isVegan &&
        other.isVegetarian == isVegetarian &&
        other.isHalal == isHalal &&
        other.isGlutenFree == isGlutenFree;
  }

  @override
  int get hashCode => Object.hash(isVegan, isVegetarian, isHalal, isGlutenFree);
}

enum MenuItemCategory {
  coffee,
  food,
  pastry,
  beverage,
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.cafeId,
    required this.name,
    required this.description,
    required this.priceLkr,
    required this.category,
    this.imageUrl,
    this.isAvailable = true,
    this.dietaryBadges = const DietaryBadges(),
  });

  final int id;
  final int cafeId;
  final String name;
  final String description;
  final double priceLkr;
  final MenuItemCategory category;
  final String? imageUrl;
  final bool isAvailable;
  final DietaryBadges dietaryBadges;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MenuItem &&
        other.id == id &&
        other.cafeId == cafeId &&
        other.name == name &&
        other.priceLkr == priceLkr &&
        other.category == category &&
        other.isAvailable == isAvailable &&
        other.dietaryBadges == dietaryBadges;
  }

  @override
  int get hashCode => Object.hash(
        id,
        cafeId,
        name,
        priceLkr,
        category,
        isAvailable,
        dietaryBadges,
      );
}
