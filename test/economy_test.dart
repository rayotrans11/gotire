import 'package:flutter_test/flutter_test.dart';
import 'package:go_tire/core/balance.dart';
import 'package:go_tire/models/daily_task.dart';
import 'package:go_tire/models/save_data.dart';
import 'package:go_tire/services/audio.dart';
import 'package:go_tire/services/storage.dart';
import 'package:go_tire/state/game_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('coins cannot go negative and unaffordable upgrades fail', () {
    final gs = GameState(
      storage: StorageService(),
      audio: AudioService()..soundEnabled = false,
      initialData: SaveData.defaults()..coins = 49,
    );

    expect(gs.buyUpgrade(UpgradeKind.power), isFalse);
    expect(gs.coins, 49);
    expect(gs.powerLvl, 0);

    gs.data.coins = 50;
    expect(gs.buyUpgrade(UpgradeKind.power), isTrue);
    expect(gs.coins, 0);
    expect(gs.powerLvl, 1);
    expect(gs.buyUpgrade(UpgradeKind.power), isFalse);
    expect(gs.coins, greaterThanOrEqualTo(0));
  });

  test('economy reward and cost formulas match specification', () {
    expect(Balance.baseCoins(distance: 200, incomeLvl: 0), 200);
    expect(Balance.baseCoins(distance: 200, incomeLvl: 5), 300);
    expect(Balance.bonusMultiplier(4), closeTo(0.0, 1e-6));
    expect(Balance.bonusMultiplier(5), closeTo(0.2, 1e-6));
    expect(Balance.bonusMultiplier(100), closeTo(2.0, 1e-6));
    expect(Balance.totalCoins(distance: 100, smashed: 10, incomeLvl: 0), 140);
    expect(Balance.gearsEarned(distance: 105, smashed: 4), 18);
    expect(Balance.powerUpgradeCost(0), 50);
    expect(Balance.incomeUpgradeCost(0), 75);
  });

  test('energy regenerates from saved timestamp and clamps at max', () {
    final t0 = DateTime(2026, 12, 22, 12, 0, 0);
    final save = SaveData.defaults(now: t0)
      ..energy = 4
      ..energyTimestampMs = t0.millisecondsSinceEpoch;
    final gs = GameState(
      storage: StorageService(),
      audio: AudioService()..soundEnabled = false,
      initialData: save,
    );

    // After 10 minutes + 5 seconds -> +2 energy.
    final t1 = t0.add(const Duration(seconds: 605));
    expect(gs.refreshTimers(now: t1), isTrue);
    expect(gs.energy, 6);

    // After 2 hours -> full (10).
    final t2 = t0.add(const Duration(hours: 2));
    expect(gs.refreshTimers(now: t2), isTrue);
    expect(gs.energy, Balance.maxEnergy);
  });

  test('daily tasks reset on a new local date', () {
    final day1 = DateTime(2026, 12, 22, 23, 50, 0);
    final save = SaveData.defaults(now: day1);
    save.daily.addProgress(DailyTaskId.totalDistance, 1000);
    save.daily.claimedTasks.add(DailyTaskId.totalDistance.name);
    save.daily.ap = 20;

    final gs = GameState(
      storage: StorageService(),
      audio: AudioService()..soundEnabled = false,
      initialData: save,
    );

    final day2 = DateTime(2026, 12, 23, 0, 5, 0);
    expect(gs.refreshTimers(now: day2), isTrue);
    expect(gs.daily.ap, 0);
    expect(gs.daily.getProgress(DailyTaskId.totalDistance), 0);
    expect(gs.daily.claimedTasks, isEmpty);
  });
}
