import 'dart:convert';

import '../core/balance.dart';
import '../core/format.dart';
import 'daily_task.dart';

/// Complete persisted game state as a single versioned JSON document.
class SaveData {
  static const int currentVersion = 1;

  int version;
  int coins;
  int gems;
  int gears;
  int powerLvl;
  int gripLvl;
  int incomeLvl;
  List<int?> grid; // Length 9; null means empty cell, 1..10 is tire tier.
  int purchaseCount;
  double bestDistance;
  int energy;
  int energyTimestampMs;
  DailyProgress daily;
  bool soundEnabled;
  bool vibrationEnabled;
  bool hasLaunchedOnce;
  bool hasSeenTutorial;

  SaveData({
    this.version = currentVersion,
    this.coins = 0,
    this.gems = 0,
    this.gears = 0,
    this.powerLvl = 0,
    this.gripLvl = 0,
    this.incomeLvl = 0,
    List<int?>? grid,
    this.purchaseCount = 0,
    this.bestDistance = 0.0,
    this.energy = Balance.maxEnergy,
    int? energyTimestampMs,
    DailyProgress? daily,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.hasLaunchedOnce = false,
    this.hasSeenTutorial = false,
  })  : grid = _normalizeGrid(grid),
        energyTimestampMs =
            energyTimestampMs ?? DateTime.now().millisecondsSinceEpoch,
        daily = daily ?? DailyProgress.fresh(Fmt.dateKey(DateTime.now()));

  static List<int?> _normalizeGrid(List<int?>? raw) {
    final result = List<int?>.filled(Balance.mergeGridSize, null);
    bool hasAny = false;
    if (raw != null) {
      for (int i = 0; i < Balance.mergeGridSize && i < raw.length; i++) {
        final v = raw[i];
        if (v != null && v >= 1 && v <= Balance.maxTireTier) {
          result[i] = v;
          hasAny = true;
        }
      }
    }
    if (!hasAny) {
      // New game (or corrupted grid) always starts with one tier-1 tire.
      result[0] = 1;
    }
    return result;
  }

  factory SaveData.defaults({DateTime? now}) {
    final ts = now ?? DateTime.now();
    return SaveData(
      coins: 0,
      gems: 0,
      gears: 0,
      powerLvl: 0,
      gripLvl: 0,
      incomeLvl: 0,
      grid: <int?>[1, null, null, null, null, null, null, null, null],
      purchaseCount: 0,
      bestDistance: 0.0,
      energy: Balance.maxEnergy,
      energyTimestampMs: ts.millisecondsSinceEpoch,
      daily: DailyProgress.fresh(Fmt.dateKey(ts)),
      soundEnabled: true,
      vibrationEnabled: true,
      hasLaunchedOnce: false,
      hasSeenTutorial: false,
    );
  }

  int get highestTier {
    int best = 1;
    for (final cell in grid) {
      if (cell != null && cell > best) best = cell;
    }
    return best;
  }

  int get tireCount => grid.where((c) => c != null).length;
  bool get isGridFull => tireCount >= Balance.mergeGridSize;

  Map<String, dynamic> toJson() => {
        'version': currentVersion,
        'coins': coins,
        'gems': gems,
        'gears': gears,
        'powerLvl': powerLvl,
        'gripLvl': gripLvl,
        'incomeLvl': incomeLvl,
        'grid': grid,
        'purchaseCount': purchaseCount,
        'bestDistance': bestDistance,
        'energy': energy,
        'energyTimestampMs': energyTimestampMs,
        'daily': daily.toJson(),
        'soundEnabled': soundEnabled,
        'vibrationEnabled': vibrationEnabled,
        'hasLaunchedOnce': hasLaunchedOnce,
        'hasSeenTutorial': hasSeenTutorial,
      };

  String toJsonString() => jsonEncode(toJson());

  static SaveData fromJsonString(String? raw, {DateTime? now}) {
    if (raw == null || raw.isEmpty) return SaveData.defaults(now: now);
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return SaveData.defaults(now: now);
      }
      return SaveData.fromJson(decoded, now: now);
    } catch (_) {
      return SaveData.defaults(now: now);
    }
  }

  factory SaveData.fromJson(Map<String, dynamic> json, {DateTime? now}) {
    final ts = now ?? DateTime.now();
    final today = Fmt.dateKey(ts);

    final rawGrid = json['grid'];
    final grid = <int?>[];
    if (rawGrid is List) {
      for (final item in rawGrid) {
        if (item == null) {
          grid.add(null);
        } else if (item is num) {
          grid.add(item.toInt());
        } else {
          grid.add(null);
        }
      }
    }

    int readNonNegInt(String key, int fallback) {
      final v = json[key];
      if (v is num) {
        final iv = v.toInt();
        return iv < 0 ? 0 : iv;
      }
      return fallback;
    }

    final rawBest = json['bestDistance'];
    final best = rawBest is num ? rawBest.toDouble().clamp(0.0, Balance.maxDistance) : 0.0;

    final rawEnergyTs = json['energyTimestampMs'];
    final energyTs =
        rawEnergyTs is num ? rawEnergyTs.toInt() : ts.millisecondsSinceEpoch;

    final rawDaily = json['daily'];
    final daily = rawDaily is Map<String, dynamic>
        ? DailyProgress.fromJson(rawDaily, today)
        : DailyProgress.fresh(today);

    return SaveData(
      version: readNonNegInt('version', currentVersion),
      coins: readNonNegInt('coins', 0),
      gems: readNonNegInt('gems', 0),
      gears: readNonNegInt('gears', 0),
      powerLvl: readNonNegInt('powerLvl', 0),
      gripLvl: readNonNegInt('gripLvl', 0),
      incomeLvl: readNonNegInt('incomeLvl', 0),
      grid: grid,
      purchaseCount: readNonNegInt('purchaseCount', 0),
      bestDistance: best,
      energy: readNonNegInt('energy', Balance.maxEnergy)
          .clamp(0, Balance.maxEnergy),
      energyTimestampMs: energyTs,
      daily: daily,
      soundEnabled:
          json['soundEnabled'] is bool ? json['soundEnabled'] as bool : true,
      vibrationEnabled: json['vibrationEnabled'] is bool
          ? json['vibrationEnabled'] as bool
          : true,
      hasLaunchedOnce: json['hasLaunchedOnce'] is bool
          ? json['hasLaunchedOnce'] as bool
          : false,
      hasSeenTutorial: json['hasSeenTutorial'] is bool
          ? json['hasSeenTutorial'] as bool
          : false,
    );
  }
}
