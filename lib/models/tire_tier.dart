import 'package:flutter/material.dart';

/// Visual definition for each of the 10 tire tiers.
class TireTier {
  final int tier;
  final String name;
  final Color treadColor;
  final Color treadHighlight;
  final Color sidewallColor;
  final Color rimColor;
  final Color hubColor;
  final Color accentColor;
  final bool hasSprinkles;
  final bool hasRivets;
  final bool hasWoodSpokes;
  final bool hasDeepTread;
  final bool hasCheeseHoles;
  final bool hasGlow;
  final bool isGold;

  const TireTier({
    required this.tier,
    required this.name,
    required this.treadColor,
    required this.treadHighlight,
    required this.sidewallColor,
    required this.rimColor,
    required this.hubColor,
    required this.accentColor,
    this.hasSprinkles = false,
    this.hasRivets = false,
    this.hasWoodSpokes = false,
    this.hasDeepTread = false,
    this.hasCheeseHoles = false,
    this.hasGlow = false,
    this.isGold = false,
  });

  static const List<TireTier> all = <TireTier>[
    TireTier(
      tier: 1,
      name: 'Rubber',
      treadColor: Color(0xFF2B2E33),
      treadHighlight: Color(0xFF4F555E),
      sidewallColor: Color(0xFF393E46),
      rimColor: Color(0xFFBEC6D1),
      hubColor: Color(0xFF7B8794),
      accentColor: Color(0xFFE1E6EC),
    ),
    TireTier(
      tier: 2,
      name: 'Steel Disc',
      treadColor: Color(0xFF434B54),
      treadHighlight: Color(0xFF6E7985),
      sidewallColor: Color(0xFF73808C),
      rimColor: Color(0xFF9AA7B2),
      hubColor: Color(0xFFCFD8DF),
      accentColor: Color(0xFF3A434C),
      hasRivets: true,
    ),
    TireTier(
      tier: 3,
      name: 'Wooden Cart',
      treadColor: Color(0xFF5D4632),
      treadHighlight: Color(0xFF8C6B4F),
      sidewallColor: Color(0xFF9B6B3F),
      rimColor: Color(0xFFC48C55),
      hubColor: Color(0xFF5A5D63),
      accentColor: Color(0xFFE2B078),
      hasWoodSpokes: true,
    ),
    TireTier(
      tier: 4,
      name: 'Tractor',
      treadColor: Color(0xFF2B2319),
      treadHighlight: Color(0xFF524231),
      sidewallColor: Color(0xFF3A2F22),
      rimColor: Color(0xFF59A81E),
      hubColor: Color(0xFF8AE038),
      accentColor: Color(0xFFFFFFFF),
      hasDeepTread: true,
    ),
    TireTier(
      tier: 5,
      name: 'Sprinkle Donut',
      treadColor: Color(0xFFB7672A),
      treadHighlight: Color(0xFFD98B45),
      sidewallColor: Color(0xFFFF68A8),
      rimColor: Color(0xFFFF88BD),
      hubColor: Color(0xFFD98B45),
      accentColor: Color(0xFFFFE55C),
      hasSprinkles: true,
    ),
    TireTier(
      tier: 6,
      name: 'Cheese Wheel',
      treadColor: Color(0xFFE0A419),
      treadHighlight: Color(0xFFFFCF4A),
      sidewallColor: Color(0xFFF6C231),
      rimColor: Color(0xFFFFDE66),
      hubColor: Color(0xFFC98B0A),
      accentColor: Color(0xFFD19112),
      hasCheeseHoles: true,
    ),
    TireTier(
      tier: 7,
      name: 'Monster Truck',
      treadColor: Color(0xFF1F2227),
      treadHighlight: Color(0xFF474E59),
      sidewallColor: Color(0xFF2C313A),
      rimColor: Color(0xFFE53935),
      hubColor: Color(0xFFFFD54F),
      accentColor: Color(0xFFFF7043),
      hasDeepTread: true,
      hasRivets: true,
    ),
    TireTier(
      tier: 8,
      name: 'Stone Wheel',
      treadColor: Color(0xFF7D8287),
      treadHighlight: Color(0xFFA7ACB2),
      sidewallColor: Color(0xFF93999E),
      rimColor: Color(0xFFB7BDC2),
      hubColor: Color(0xFF61656B),
      accentColor: Color(0xFFD6DCE0),
      hasCheeseHoles: true,
    ),
    TireTier(
      tier: 9,
      name: 'Neon',
      treadColor: Color(0xFF181C2E),
      treadHighlight: Color(0xFF00F0FF),
      sidewallColor: Color(0xFF242A47),
      rimColor: Color(0xFF00E5FF),
      hubColor: Color(0xFFFF2FD2),
      accentColor: Color(0xFF76FF03),
      hasGlow: true,
    ),
    TireTier(
      tier: 10,
      name: 'Golden',
      treadColor: Color(0xFFC48200),
      treadHighlight: Color(0xFFFFEA70),
      sidewallColor: Color(0xFFFFC126),
      rimColor: Color(0xFFFFE46B),
      hubColor: Color(0xFFFFF5B8),
      accentColor: Color(0xFFFFFFFF),
      hasRivets: true,
      hasGlow: true,
      isGold: true,
    ),
  ];

  static TireTier of(int tier) {
    final idx = (tier - 1).clamp(0, all.length - 1);
    return all[idx];
  }
}
