class VendorMenuItem {
  const VendorMenuItem({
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

  VendorMenuItem copyWith({
    int? id,
    String? name,
    String? description,
    double? priceLkr,
    String? category,
    bool? isInStock,
    bool? isVegan,
    bool? isHalal,
    bool? isOrganic,
    bool? isPlasticFree,
  }) {
    return VendorMenuItem(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      priceLkr: priceLkr ?? this.priceLkr,
      category: category ?? this.category,
      isInStock: isInStock ?? this.isInStock,
      isVegan: isVegan ?? this.isVegan,
      isHalal: isHalal ?? this.isHalal,
      isOrganic: isOrganic ?? this.isOrganic,
      isPlasticFree: isPlasticFree ?? this.isPlasticFree,
    );
  }
}
