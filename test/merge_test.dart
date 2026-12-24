import 'package:flutter_test/flutter_test.dart';
import 'package:go_tire/core/balance.dart';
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

  test('merge same tier creates tier+1 and equips highest automatically', () {
    final save = SaveData.defaults()
      ..grid[0] = 2
      ..grid[1] = 2;
    final gs = GameState(
      storage: StorageService(),
      audio: AudioService()..soundEnabled = false,
      initialData: save,
    );

    expect(gs.highestTier, 2);
    expect(gs.moveOrMerge(0, 1), isTrue);
    expect(gs.grid[0], isNull);
    expect(gs.grid[1], 3);
    expect(gs.highestTier, 3);
  });

  test('move to empty cell works and never merges with empty', () {
    final save = SaveData.defaults()..grid[0] = 1;
    final gs = GameState(
      storage: StorageService(),
      audio: AudioService()..soundEnabled = false,
      initialData: save,
    );

    expect(gs.moveOrMerge(0, 4), isFalse);
    expect(gs.grid[0], isNull);
    expect(gs.grid[4], 1);
  });

  test('full grid blocks buying a new tire', () {
    final full = List<int?>.filled(Balance.mergeGridSize, 1);
    final save = SaveData.defaults()
      ..grid = full
      ..gears = 99999;
    final gs = GameState(
      storage: StorageService(),
      audio: AudioService()..soundEnabled = false,
      initialData: save,
    );

    expect(gs.isGridFull, isTrue);
    expect(gs.canAffordBuyTire, isFalse);
    expect(gs.buyTire(), isFalse);
  });

  test('last remaining tire cannot be deleted', () {
    final save = SaveData.defaults();
    final gs = GameState(
      storage: StorageService(),
      audio: AudioService()..soundEnabled = false,
      initialData: save,
    );

    expect(gs.deleteTire(0), isFalse);
    expect(gs.grid[0], 1);

    gs.data.grid[1] = 1;
    expect(gs.deleteTire(0), isTrue);
    expect(gs.grid[0], isNull);
    expect(gs.deleteTire(1), isFalse);
    expect(gs.grid[1], 1);
  });

  test('corrupt save JSON falls back safely to defaults', () {
    final recovered = SaveData.fromJsonString('{not valid json!!!');
    expect(recovered.coins, 0);
    expect(recovered.highestTier, 1);
    expect(recovered.energy, Balance.maxEnergy);
    expect(recovered.tireCount, 1);
  });
}
