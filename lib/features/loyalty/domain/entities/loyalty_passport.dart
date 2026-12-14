class LoyaltyPassport {
  const LoyaltyPassport({
    required this.stampsCount,
    this.totalSlots = 6,
    this.freeCoffeeThreshold = 5,
    this.redeemedCoffees = 0,
  });

  final int stampsCount;
  final int totalSlots;
  final int freeCoffeeThreshold;
  final int redeemedCoffees;

  bool get canRedeemFreeCoffee => stampsCount >= freeCoffeeThreshold;

  int get stampsRemaining =>
      (freeCoffeeThreshold - stampsCount).clamp(0, freeCoffeeThreshold);

  LoyaltyPassport copyWith({
    int? stampsCount,
    int? totalSlots,
    int? freeCoffeeThreshold,
    int? redeemedCoffees,
  }) {
    return LoyaltyPassport(
      stampsCount: stampsCount ?? this.stampsCount,
      totalSlots: totalSlots ?? this.totalSlots,
      freeCoffeeThreshold: freeCoffeeThreshold ?? this.freeCoffeeThreshold,
      redeemedCoffees: redeemedCoffees ?? this.redeemedCoffees,
    );
  }
}
