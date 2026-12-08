import 'menu_item.dart';

class Cafe {
  const Cafe({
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
    this.dietaryBadges = const DietaryBadges(),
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
  final DietaryBadges dietaryBadges;
  final List<MenuItem> menuItems;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Cafe &&
        other.id == id &&
        other.name == name &&
        other.address == address &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.hasWifi == hasWifi &&
        other.hasAc == hasAc &&
        other.hasOutdoorSeating == hasOutdoorSeating &&
        other.dietaryBadges == dietaryBadges;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        address,
        latitude,
        longitude,
        hasWifi,
        hasAc,
        hasOutdoorSeating,
        dietaryBadges,
      );
}
