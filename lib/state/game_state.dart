import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/balance.dart';
import '../core/format.dart';
import '../models/daily_task.dart';
import '../models/save_data.dart';
import '../models/tire_tier.dart';
import '../services/ad_config_service.dart';
import '../services/audio.dart';
import '../services/rewarded_ad.dart';
import '../services/storage.dart';
import '../services/unity_ads_service.dart';

enum UpgradeKind { power, grip, income }

/// Central application state managing economy, upgrades, merge grid, energy
/// regeneration, daily tasks, settings, ads, and persistence.
class GameState extends ChangeNotifier {
  final StorageService storage;
  final AudioService audio;
  final RewardedAd rewardedAd;
  final InterstitialAdHandler? interstitialAd;

  AdConfig _adConfig;
  int _uiButtonClicks = 0;
  DateTime? _lastInterstitialAt;

  SaveData data;
  Timer? _clockTimer;
  int _playTimeBuffer = 0;

  GameState({
    required this.storage,
    required this.audio,
    RewardedAd? rewardedAd,
    this.interstitialAd,
    AdConfig? adConfig,
    SaveData? initialData,
  })  : rewardedAd = rewardedAd ?? const FakeRewardedAd(),
        _adConfig = adConfig ?? AdConfig.defaults(),
        data = initialData ?? SaveData.defaults() {
    audio.setSoundEnabled(data.soundEnabled);
    audio.vibrationEnabled = data.vibrationEnabled;
  }

  /// Active remote-controlled ad configuration.
  AdConfig get adConfig => _adConfig;

  /// Updates the active ad configuration (fetched from GitHub JSON).
  void updateAdConfig(AdConfig config) {
    _adConfig = config;
    notifyListeners();
  }

  /// Current non-Settings UI button click count toward the next interstitial.
  int get uiButtonClicks => _uiButtonClicks;

  /// Records a non-Settings UI button tap and triggers an interstitial based on
  /// [adConfig.clicksToShowAd], [adConfig.interstitialEnabled], and
  /// [adConfig.minSecondsBetweenInterstitials].
  void onUiButtonPressed({DateTime? now}) {
    if (interstitialAd == null || !_adConfig.interstitialEnabled) return;
    _uiButtonClicks++;
    final threshold = _adConfig.clicksToShowAd < 1 ? 1 : _adConfig.clicksToShowAd;
    if (_uiButtonClicks < threshold) return;

    final ts = now ?? DateTime.now();
    final last = _lastInterstitialAt;
    if (last != null && _adConfig.minSecondsBetweenInterstitials > 0) {
      final elapsed = ts.difference(last).inSeconds;
      if (elapsed < _adConfig.minSecondsBetweenInterstitials) {
        return;
      }
    }

    _uiButtonClicks = 0;
    _lastInterstitialAt = ts;
    unawaited(interstitialAd!.showInterstitial());
  }

  Future<void> init({DateTime? now}) async {
    await storage.init();
    data = await storage.load(now: now);
    audio.setSoundEnabled(data.soundEnabled);
    audio.vibrationEnabled = data.vibrationEnabled;
    refreshTimers(now: now);
    _startClockTimer();
    notifyListeners();
  }

  void _startClockTimer() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final changed = refreshTimers();
      _playTimeBuffer++;
      if (_playTimeBuffer >= 5) {
        data.daily.addProgress(DailyTaskId.playTime, _playTimeBuffer);
        _playTimeBuffer = 0;
        _saveQuietly();
        notifyListeners();
        return;
      }
      if (changed) notifyListeners();
    });
  }

  // --- Getters ---
  int get coins => data.coins;
  int get gems => data.gems;
  int get gears => data.gears;
  int get powerLvl => data.powerLvl;
  int get gripLvl => data.gripLvl;
  int get incomeLvl => data.incomeLvl;
  double get bestDistance => data.bestDistance;
  int get energy => data.energy;
  List<int?> get grid => List.unmodifiable(data.grid);
  int get purchaseCount => data.purchaseCount;
  int get highestTier => data.highestTier;
  TireTier get equippedTire => TireTier.of(data.highestTier);
  bool get isGridFull => data.isGridFull;
  bool get hasLaunchedOnce => data.hasLaunchedOnce;
  bool get hasSeenTutorial => data.hasSeenTutorial;
  bool get soundEnabled => data.soundEnabled;
  bool get vibrationEnabled => data.vibrationEnabled;
  DailyProgress get daily => data.daily;

  int get nextBuyTier => Balance.buyTireTier(data.highestTier);
  int get nextBuyCost => Balance.buyTireGearCost(data.purchaseCount);

  bool get canAffordBuyTire => !isGridFull && data.gears >= nextBuyCost;

  bool get hasMergeAvailable {
    final counts = <int, int>{};
    for (final cell in data.grid) {
      if (cell != null && cell < Balance.maxTireTier) {
        counts[cell] = (counts[cell] ?? 0) + 1;
        if (counts[cell]! >= 2) return true;
      }
    }
    return canAffordBuyTire;
  }

  bool get hasDailyClaimable => data.daily.hasAnyClaimable;

  int upgradeCost(UpgradeKind kind) {
    switch (kind) {
      case UpgradeKind.power:
        return Balance.powerUpgradeCost(data.powerLvl);
      case UpgradeKind.grip:
        return Balance.gripUpgradeCost(data.gripLvl);
      case UpgradeKind.income:
        return Balance.incomeUpgradeCost(data.incomeLvl);
    }
  }

  int upgradeLevel(UpgradeKind kind) {
    switch (kind) {
      case UpgradeKind.power:
        return data.powerLvl;
      case UpgradeKind.grip:
        return data.gripLvl;
      case UpgradeKind.income:
        return data.incomeLvl;
    }
  }

  bool canAffordUpgrade(UpgradeKind kind) => data.coins >= upgradeCost(kind);

  /// Seconds until next energy point, or 0 when full.
  int secondsToNextEnergy({DateTime? now}) {
    if (data.energy >= Balance.maxEnergy) return 0;
    final currentMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final elapsedSec = ((currentMs - data.energyTimestampMs) / 1000).floor();
    final rem = Balance.energyRegenSeconds - (elapsedSec % Balance.energyRegenSeconds);
    return rem.clamp(1, Balance.energyRegenSeconds);
  }

  /// Refreshes energy regeneration from saved timestamp and resets daily tasks
  /// when local date changes.
  bool refreshTimers({DateTime? now}) {
    final ts = now ?? DateTime.now();
    bool changed = false;

    // Energy regeneration.
    if (data.energy < Balance.maxEnergy) {
      final elapsedSec =
          ((ts.millisecondsSinceEpoch - data.energyTimestampMs) / 1000).floor();
      if (elapsedSec >= Balance.energyRegenSeconds) {
        final gained = elapsedSec ~/ Balance.energyRegenSeconds;
        data.energy = (data.energy + gained).clamp(0, Balance.maxEnergy);
        if (data.energy >= Balance.maxEnergy) {
          data.energyTimestampMs = ts.millisecondsSinceEpoch;
        } else {
          data.energyTimestampMs += gained * Balance.energyRegenSeconds * 1000;
        }
        changed = true;
      }
    }

    // Daily local midnight reset.
    final today = Fmt.dateKey(ts);
    if (data.daily.dateKey != today) {
      data.daily = DailyProgress.fresh(today);
      changed = true;
    }

    if (changed) _saveQuietly();
    return changed;
  }

  // --- Gameplay actions ---
  bool tryStartRun({DateTime? now}) {
    refreshTimers(now: now);
    if (data.energy < Balance.energyPerRun) return false;
    final wasFull = data.energy >= Balance.maxEnergy;
    data.energy -= Balance.energyPerRun;
    if (wasFull) {
      data.energyTimestampMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    }
    data.hasLaunchedOnce = true;
    _saveQuietly();
    notifyListeners();
    return true;
  }

  bool refillEnergyWithGems({DateTime? now}) {
    if (data.energy >= Balance.maxEnergy) return false;
    if (data.gems < Balance.energyRefillGemCost) return false;
    data.gems -= Balance.energyRefillGemCost;
    data.energy = Balance.maxEnergy;
    data.energyTimestampMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    audio.playButton();
    _saveQuietly();
    notifyListeners();
    return true;
  }

  void grantRunRewards({
    required double distance,
    required int smashed,
    required int multiplier,
  }) {
    final base = Balance.baseCoins(distance: distance, incomeLvl: data.incomeLvl);
    final bonus = Balance.bonusCoins(base: base, smashed: smashed);
    final earnedCoins = (base + bonus) * multiplier;
    final earnedGears = Balance.gearsEarned(distance: distance, smashed: smashed);

    data.coins += earnedCoins;
    data.gears += earnedGears;
    if (distance > data.bestDistance) {
      data.bestDistance = distance;
    }

    data.daily.addProgress(DailyTaskId.totalDistance, distance.floor());
    data.daily.addProgress(DailyTaskId.smashObstacles, smashed);

    audio.playCoin();
    _saveQuietly();
    notifyListeners();
  }

  bool buyUpgrade(UpgradeKind kind) {
    final cost = upgradeCost(kind);
    if (data.coins < cost) return false;
    data.coins -= cost;
    switch (kind) {
      case UpgradeKind.power:
        data.powerLvl++;
      case UpgradeKind.grip:
        data.gripLvl++;
      case UpgradeKind.income:
        data.incomeLvl++;
    }
    data.daily.addProgress(DailyTaskId.buyUpgrades, 1);
    audio.playButton();
    _saveQuietly();
    notifyListeners();
    return true;
  }

  // --- Merge actions ---
  bool buyTire() {
    if (isGridFull) return false;
    final cost = nextBuyCost;
    if (data.gears < cost) return false;
    final emptyIdx = data.grid.indexOf(null);
    if (emptyIdx < 0) return false;

    data.gears -= cost;
    data.grid[emptyIdx] = nextBuyTier;
    data.purchaseCount++;
    audio.playButton();
    _saveQuietly();
    notifyListeners();
    return true;
  }

  /// Moves or merges tire from [fromIdx] to [toIdx].
  /// Returns true if a merge occurred.
  bool moveOrMerge(int fromIdx, int toIdx) {
    if (fromIdx == toIdx) return false;
    if (fromIdx < 0 || fromIdx >= Balance.mergeGridSize) return false;
    if (toIdx < 0 || toIdx >= Balance.mergeGridSize) return false;

    final src = data.grid[fromIdx];
    if (src == null) return false;
    final dst = data.grid[toIdx];

    if (dst == null) {
      // Move to empty cell.
      data.grid[toIdx] = src;
      data.grid[fromIdx] = null;
      _saveQuietly();
      notifyListeners();
      return false;
    }

    if (src == dst && src < Balance.maxTireTier) {
      // Merge into tier + 1!
      data.grid[toIdx] = src + 1;
      data.grid[fromIdx] = null;
      data.daily.addProgress(DailyTaskId.mergeTires, 1);
      audio.playMerge();
      _saveQuietly();
      notifyListeners();
      return true;
    }

    // Swap two different tires so dragging always feels responsive.
    data.grid[toIdx] = src;
    data.grid[fromIdx] = dst;
    _saveQuietly();
    notifyListeners();
    return false;
  }

  /// Deletes a tire from [index]. Never deletes the last remaining tire.
  bool deleteTire(int index) {
    if (index < 0 || index >= Balance.mergeGridSize) return false;
    if (data.grid[index] == null) return false;
    if (data.tireCount <= 1) return false;

    data.grid[index] = null;
    audio.playButton();
    _saveQuietly();
    notifyListeners();
    return true;
  }

  // --- Daily task actions ---
  void recordVideoWatched() {
    data.daily.addProgress(DailyTaskId.watchVideos, 1);
    _saveQuietly();
    notifyListeners();
  }

  bool claimTask(DailyTaskId id) {
    if (!data.daily.isReady(id)) return false;
    final def = DailyTaskDef.byId(id);
    data.daily.claimedTasks.add(id.name);
    data.daily.ap = (data.daily.ap + def.apReward).clamp(0, 100);
    data.gems += def.gemReward;
    audio.playCoin();
    _saveQuietly();
    notifyListeners();
    return true;
  }

  bool claimChest(int threshold) {
    if (!data.daily.isChestReady(threshold)) return false;
    final idx = Balance.chestThresholds.indexOf(threshold);
    if (idx < 0) return false;
    data.daily.claimedChests.add(threshold);
    data.gems += Balance.chestGemRewards[idx];
    audio.playRecord();
    _saveQuietly();
    notifyListeners();
    return true;
  }

  // --- Tutorial ---
  void completeTutorial() {
    if (data.hasSeenTutorial) return;
    data.hasSeenTutorial = true;
    audio.playButton();
    _saveQuietly();
    notifyListeners();
  }

  void replayTutorial() {
    data.hasSeenTutorial = false;
    audio.playButton();
    _saveQuietly();
    notifyListeners();
  }

  // --- Settings ---
  void toggleSound() {
    data.soundEnabled = !data.soundEnabled;
    audio.setSoundEnabled(data.soundEnabled);
    audio.playButton();
    _saveQuietly();
    notifyListeners();
  }

  void toggleVibration() {
    data.vibrationEnabled = !data.vibrationEnabled;
    audio.vibrationEnabled = data.vibrationEnabled;
    audio.playButton();
    _saveQuietly();
    notifyListeners();
  }

  Future<void> resetProgress() async {
    data = SaveData.defaults();
    audio.setSoundEnabled(data.soundEnabled);
    audio.vibrationEnabled = data.vibrationEnabled;
    await storage.save(data);
    notifyListeners();
  }

  Future<void> saveNow() async {
    await storage.save(data);
  }

  void _saveQuietly() {
    storage.save(data);
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }
}
