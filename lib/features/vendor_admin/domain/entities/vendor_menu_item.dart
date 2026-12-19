class VendorMenuItem {
  const VendorMenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.priceLkr,
    this.category = 'coffee',
    this.isInStock = true,
    this.isVegan = false,
    this.isVegetarian = false,
    this.isHalal = false,
    this.isGlutenFree = false,
    this.isOrganic = false,
    this.isPlasticFree = false,
  });

  /// 0 for an item that has not been created on the server yet.
  final int id;
  final String name;
  final String description;
  final double priceLkr;
  final String category;
  final bool isInStock;
  final bool isVegan;
  final bool isVegetarian;
  final bool isHalal;
  final bool isGlutenFree;
  final bool isOrganic;
  final bool isPlasticFree;

  List<String> get badges => [
    if (isVegan) 'Vegan',
    if (isVegetarian && !isVegan) 'Vegetarian',
    if (isHalal) 'Halal',
    if (isGlutenFree) 'Gluten-free',
    if (isOrganic) 'Organic',
    if (isPlasticFree) 'Plastic-free',
  ];

  VendorMenuItem copyWith({
    String? name,
    String? description,
    double? priceLkr,
    String? category,
    bool? isInStock,
    bool? isVegan,
    bool? isVegetarian,
    bool? isHalal,
    bool? isGlutenFree,
    bool? isOrganic,
    bool? isPlasticFree,
  }) {
    return VendorMenuItem(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      priceLkr: priceLkr ?? this.priceLkr,
      category: category ?? this.category,
      isInStock: isInStock ?? this.isInStock,
      isVegan: isVegan ?? this.isVegan,
      isVegetarian: isVegetarian ?? this.isVegetarian,
      isHalal: isHalal ?? this.isHalal,
      isGlutenFree: isGlutenFree ?? this.isGlutenFree,
      isOrganic: isOrganic ?? this.isOrganic,
      isPlasticFree: isPlasticFree ?? this.isPlasticFree,
    );
  }
}
