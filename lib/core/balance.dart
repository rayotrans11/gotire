import 'dart:math' as math;

/// All game tuning, physics, track, economy, and daily-task constants.
class Balance {
  Balance._();

  // Reference layout dimensions.
  static const double refWidth = 405.0;
  static const double refHeight = 720.0;

  // Simulation loop.
  static const double fixedDt = 1.0 / 120.0;
  static const double maxFrameDt = 0.1;

  // Camera & rendering.
  static const double nearPlane = 0.5;
  static const double fogStart = 60.0;
  static const double fogEnd = 180.0;
  static const double cameraFovFactor = 0.65;
  static const double horizonRatio = 0.18;
  static const double aimCameraHeight = 4.0;
  static const double aimCameraBack = 5.0;
  static const double rollCameraHeight = 4.0;
  static const double rollCameraBack = 6.0;

  // World & road geometry.
  static const double roadWidth = 8.0;
  static const double roadHalfWidth = 4.0;
  static const double tireRadius = 0.7;
  static const double tireWidth = 0.45;
  static const double tireHalfWidth = tireWidth / 2.0;
  static const double tireMaxX = 3.6;
  static const double maxDistance = 4000.0;

  // Aiming & physics.
  static const double maxAimAngleDeg = 12.0;
  static const double maxAimAngleRad = maxAimAngleDeg * math.pi / 180.0;
  static const double minLaunchCharge = 0.15;
  static const double aimVxFactor = 0.25;
  static const double maxSideSpeed = 7.0;
  static const double edgePenaltyRatio = 0.05;
  static const double edgePenaltyCooldown = 0.5;
  static const double minStopSpeed = 1.0;

  // Obstacles & track generation.
  static const double trackEmptyStart = 30.0;
  static const double rowSpacingMin = 14.0;
  static const double rowSpacingMax = 22.0;
  static const double minGapWidth = 2.0;
  static const double heavyObstacleStart = 300.0;
  static const double boostSpacing = 150.0;
  static const double signInterval = 100.0;
  static const double boostGain = 8.0;
  static const double debrisLifetime = 2.0;
  static const double gravity = 18.0;

  // Economy & upgrades.
  static const double powerBaseCost = 50.0;
  static const double gripBaseCost = 50.0;
  static const double incomeBaseCost = 75.0;
  static const double upgradeCostGrowth = 1.15;
  static const double buyTireBaseCost = 100.0;
  static const double buyTireCostGrowth = 1.10;
  static const List<int> resultMultipliers = <int>[2, 3, 5, 3, 2];

  // Energy.
  static const int maxEnergy = 10;
  static const int energyPerRun = 1;
  static const int energyRegenSeconds = 300; // 5 minutes
  static const int energyRefillGemCost = 50;

  // Merge grid.
  static const int mergeGridCols = 3;
  static const int mergeGridRows = 3;
  static const int mergeGridSize = mergeGridCols * mergeGridRows;
  static const int maxTireTier = 10;

  // Daily chest milestones (AP% -> gems).
  static const List<int> chestThresholds = <int>[25, 50, 75, 100];
  static const List<int> chestGemRewards = <int>[20, 30, 50, 100];

  static double launchSpeed({
    required int powerLvl,
    required int tier,
    required double charge,
  }) {
    final c = charge.clamp(0.0, 1.0);
    return (28.0 + 1.6 * powerLvl + 4.0 * (tier - 1)) * (0.6 + 0.4 * c);
  }

  static double friction(int gripLvl) {
    final reduction = math.min(0.30, 0.01 * gripLvl);
    return 2.0 * (1.0 - reduction);
  }

  static double actualSpeedLoss({
    required double baseLoss,
    required int tier,
    required int powerLvl,
  }) {
    return baseLoss / (1.0 + 0.25 * (tier - 1) + 0.03 * powerLvl);
  }

  static int baseCoins({
    required double distance,
    required int incomeLvl,
  }) {
    return (distance * (1.0 + 0.10 * incomeLvl)).floor();
  }

  static double bonusMultiplier(int smashed) {
    return math.min(2.0, (smashed ~/ 5) * 0.2);
  }

  static int bonusCoins({
    required int base,
    required int smashed,
  }) {
    return (base * bonusMultiplier(smashed)).floor();
  }

  static int totalCoins({
    required double distance,
    required int smashed,
    required int incomeLvl,
  }) {
    final base = baseCoins(distance: distance, incomeLvl: incomeLvl);
    return base + bonusCoins(base: base, smashed: smashed);
  }

  static int gearsEarned({
    required double distance,
    required int smashed,
  }) {
    return (distance / 10.0).floor() + 2 * smashed;
  }

  static int powerUpgradeCost(int level) {
    return (powerBaseCost * math.pow(upgradeCostGrowth, level)).round();
  }

  static int gripUpgradeCost(int level) {
    return (gripBaseCost * math.pow(upgradeCostGrowth, level)).round();
  }

  static int incomeUpgradeCost(int level) {
    return (incomeBaseCost * math.pow(upgradeCostGrowth, level)).round();
  }

  static int buyTireGearCost(int purchases) {
    return (buyTireBaseCost * math.pow(buyTireCostGrowth, purchases)).round();
  }

  static int buyTireTier(int highestTier) {
    return math.max(1, highestTier - 3);
  }
}
