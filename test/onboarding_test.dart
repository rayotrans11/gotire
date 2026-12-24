import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_tire/models/save_data.dart';
import 'package:go_tire/screens/loading.dart';
import 'package:go_tire/services/audio.dart';
import 'package:go_tire/services/storage.dart';
import 'package:go_tire/services/unity_ads_service.dart';
import 'package:go_tire/state/game_state.dart';
import 'package:go_tire/widgets/tutorial_overlay.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SpyInterstitialAd implements InterstitialAdHandler {
  int showCount = 0;

  @override
  Future<void> showInterstitial() async => showCount++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('hasSeenTutorial defaults false, persists, and replays', () {
    final fresh = SaveData.defaults();
    expect(fresh.hasSeenTutorial, isFalse);

    final gs = GameState(
      storage: StorageService(),
      audio: AudioService()..soundEnabled = false,
      initialData: fresh,
    );

    gs.completeTutorial();
    expect(gs.hasSeenTutorial, isTrue);

    final roundTripped = SaveData.fromJsonString(gs.data.toJsonString());
    expect(roundTripped.hasSeenTutorial, isTrue);

    gs.replayTutorial();
    expect(gs.hasSeenTutorial, isFalse);
  });

  test('legacy save JSON without hasSeenTutorial safely defaults false', () {
    final legacy = SaveData.fromJsonString('{"coins":120,"powerLvl":2}');
    expect(legacy.coins, 120);
    expect(legacy.hasSeenTutorial, isFalse);
  });

  testWidgets('LoadingScreen displays brand title, progress, and status',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LoadingScreen(progress: 0.65, statusText: 'Loading progress...'),
      ),
    );
    expect(find.text('GO TIRE'), findsWidgets);
    expect(find.text('65%'), findsWidgets);
    expect(find.text('Loading progress...'), findsOneWidget);
  });

  testWidgets('TutorialOverlay navigates steps and excludes interstitial clicks',
      (tester) async {
    final spy = _SpyInterstitialAd();
    final gs = GameState(
      storage: StorageService(),
      audio: AudioService()..soundEnabled = false,
      interstitialAd: spy,
    );
    bool completed = false;

    await tester.pumpWidget(
      ChangeNotifierProvider<GameState>.value(
        value: gs,
        child: MaterialApp(
          home: Scaffold(
            body: TutorialOverlay(
              steps: const [
                TutorialStep(
                  title: 'STEP ONE',
                  description: 'First instruction',
                  icon: Icons.bolt_rounded,
                  accentColor: Colors.orange,
                ),
                TutorialStep(
                  title: 'STEP TWO',
                  description: 'Second instruction',
                  icon: Icons.star_rounded,
                  accentColor: Colors.green,
                ),
              ],
              onComplete: () => completed = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('STEP ONE'), findsWidgets);
    expect(find.text('NEXT'), findsWidgets);

    await tester.tap(find.text('NEXT').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('STEP TWO'), findsWidgets);
    expect(find.text("LET'S ROLL!"), findsWidgets);

    await tester.tap(find.text('BACK').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('STEP ONE'), findsWidgets);

    await tester.tap(find.text('NEXT').last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text("LET'S ROLL!").last);
    await tester.pump(const Duration(milliseconds: 300));

    expect(completed, isTrue);
    expect(gs.uiButtonClicks, 0);
    expect(spy.showCount, 0);
  });
}
