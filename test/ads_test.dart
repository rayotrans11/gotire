import 'package:flutter_test/flutter_test.dart';
import 'package:go_tire/services/ad_config_service.dart';
import 'package:go_tire/services/audio.dart';
import 'package:go_tire/services/storage.dart';
import 'package:go_tire/services/unity_ads_service.dart';
import 'package:go_tire/state/game_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SpyInterstitialAd implements InterstitialAdHandler {
  int showCount = 0;

  @override
  Future<void> showInterstitial() async {
    showCount++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('Unity Ads constants match requested iOS and Android IDs', () {
    expect(UnityAdsService.iosGameId, '6255319');
    expect(UnityAdsService.iosInterstitialPlacementId, 'Interstitial_iOS');
    expect(UnityAdsService.iosRewardedPlacementId, 'Rewarded_iOS');

    expect(UnityAdsService.androidGameId, '6255318');
    expect(
      UnityAdsService.androidInterstitialPlacementId,
      'Interstitial_Android',
    );
    expect(UnityAdsService.androidRewardedPlacementId, 'Rewarded_Android');

    expect(UnityAdsService.interstitialClickInterval, 4);
  });

  test('interstitial triggers on every 4th UI button click', () {
    final spy = _SpyInterstitialAd();
    final t0 = DateTime(2026, 12, 24, 12, 0, 0);
    final gs = GameState(
      storage: StorageService(),
      audio: AudioService()..soundEnabled = false,
      interstitialAd: spy,
      adConfig: const AdConfig(
        clicksToShowAd: 4,
        interstitialEnabled: true,
        rewardedEnabled: true,
        minSecondsBetweenInterstitials: 0,
      ),
    );

    gs.onUiButtonPressed(now: t0); // 1
    gs.onUiButtonPressed(now: t0); // 2
    gs.onUiButtonPressed(now: t0); // 3
    expect(spy.showCount, 0);

    gs.onUiButtonPressed(now: t0); // 4 -> show!
    expect(spy.showCount, 1);

    gs.onUiButtonPressed(now: t0); // 1
    gs.onUiButtonPressed(now: t0); // 2
    gs.onUiButtonPressed(now: t0); // 3
    expect(spy.showCount, 1);

    gs.onUiButtonPressed(now: t0); // 4 -> show!
    expect(spy.showCount, 2);
  });

  test('AdConfig dynamically controls click threshold, enable toggle, and cooldown', () {
    final spy = _SpyInterstitialAd();
    final t0 = DateTime(2026, 12, 24, 12, 0, 0);
    final gs = GameState(
      storage: StorageService(),
      audio: AudioService()..soundEnabled = false,
      interstitialAd: spy,
      adConfig: const AdConfig(
        clicksToShowAd: 2,
        interstitialEnabled: false,
        rewardedEnabled: true,
        minSecondsBetweenInterstitials: 15,
      ),
    );

    // Disabled -> never shows.
    gs.onUiButtonPressed(now: t0);
    gs.onUiButtonPressed(now: t0);
    expect(spy.showCount, 0);

    // Enable with 2-click threshold and 15 s cooldown.
    gs.updateAdConfig(const AdConfig(
      clicksToShowAd: 2,
      interstitialEnabled: true,
      rewardedEnabled: true,
      minSecondsBetweenInterstitials: 15,
    ));
    gs.onUiButtonPressed(now: t0);
    gs.onUiButtonPressed(now: t0);
    expect(spy.showCount, 1);

    // Within cooldown window -> suppressed.
    gs.onUiButtonPressed(now: t0.add(const Duration(seconds: 5)));
    gs.onUiButtonPressed(now: t0.add(const Duration(seconds: 10)));
    expect(spy.showCount, 1);

    // After cooldown expires -> shows again.
    gs.onUiButtonPressed(now: t0.add(const Duration(seconds: 16)));
    expect(spy.showCount, 2);
  });

  test('AdConfigService parses, caches, and falls back when offline', () async {
    final onlineService = AdConfigService(
      fetcher: (_) async => '''
{
  "clicks_to_show_ad": 6,
  "interstitial_enabled": false,
  "rewarded_enabled": true,
  "min_seconds_between_interstitials": 30,
  "version": 2
}
''',
    );
    final loaded = await onlineService.refresh();
    expect(loaded.clicksToShowAd, 6);
    expect(loaded.interstitialEnabled, isFalse);
    expect(loaded.rewardedEnabled, isTrue);
    expect(loaded.minSecondsBetweenInterstitials, 30);
    expect(loaded.version, 2);

    // Subsequent offline fetch returns cached config.
    final offlineService = AdConfigService(fetcher: (_) async => null);
    final fallback = await offlineService.refresh();
    expect(fallback.clicksToShowAd, 6);
    expect(fallback.interstitialEnabled, isFalse);
    expect(fallback.minSecondsBetweenInterstitials, 30);
    expect(fallback.version, 2);
  });

  test('AdConfig.tryParse rejects malformed JSON safely', () {
    expect(AdConfig.tryParse('{bad json'), isNull);
    expect(AdConfig.tryParse(''), isNull);
    expect(AdConfig.tryParse(null), isNull);
  });
}
