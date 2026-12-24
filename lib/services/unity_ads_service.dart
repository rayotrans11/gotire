import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:unity_ads_plugin/unity_ads_plugin.dart';

import 'ad_config_service.dart';
import 'rewarded_ad.dart';

/// Abstraction for interstitial ads so tests can verify click cadence cleanly.
abstract class InterstitialAdHandler {
  Future<void> showInterstitial();
}

/// Real Unity Ads integration for Go Tire.
///
/// Uses:
/// - iOS: Game ID `6255319`, `Interstitial_iOS`, `Rewarded_iOS`
/// - Android: Game ID `6255318`, `Interstitial_Android`, `Rewarded_Android`
class UnityAdsService implements RewardedAd, InterstitialAdHandler {
  static const String iosGameId = '6255319';
  static const String iosInterstitialPlacementId = 'Interstitial_iOS';
  static const String iosRewardedPlacementId = 'Rewarded_iOS';

  static const String androidGameId = '6255318';
  static const String androidInterstitialPlacementId = 'Interstitial_Android';
  static const String androidRewardedPlacementId = 'Rewarded_Android';

  static String get gameId => defaultTargetPlatform == TargetPlatform.android
      ? androidGameId
      : iosGameId;

  static String get interstitialPlacementId =>
      defaultTargetPlatform == TargetPlatform.android
          ? androidInterstitialPlacementId
          : iosInterstitialPlacementId;

  static String get rewardedPlacementId =>
      defaultTargetPlatform == TargetPlatform.android
          ? androidRewardedPlacementId
          : iosRewardedPlacementId;

  static const int interstitialClickInterval = 4;

  final bool testMode;

  AdConfig _config;
  DateTime? _lastInterstitialShownAt;
  bool _initialized = false;
  bool _initializing = false;
  bool _interstitialLoaded = false;
  bool _rewardedLoaded = false;
  bool _showingAd = false;

  UnityAdsService({
    bool? testMode,
    AdConfig? config,
  })  : testMode = testMode ?? kDebugMode,
        _config = config ?? AdConfig.defaults();

  AdConfig get config => _config;

  /// Updates the active remote ad configuration at runtime.
  void updateConfig(AdConfig config) {
    _config = config;
    if (_initialized) {
      if (_config.interstitialEnabled && !_interstitialLoaded) {
        _loadInterstitial();
      }
      if (_config.rewardedEnabled && !_rewardedLoaded) {
        _loadRewarded();
      }
    }
  }

  bool get _isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
  }

  /// Initializes the Unity Ads SDK and preloads both placements.
  Future<void> init() async {
    if (!_isSupportedPlatform || _initialized || _initializing) return;
    _initializing = true;
    try {
      await UnityAds.init(
        gameId: gameId,
        testMode: testMode,
        onComplete: () {
          _initialized = true;
          _initializing = false;
          _loadInterstitial();
          _loadRewarded();
        },
        onFailed: (error, message) {
          _initialized = false;
          _initializing = false;
          debugPrint('UnityAds init failed ($error): $message');
        },
      );
    } catch (e) {
      _initializing = false;
      debugPrint('UnityAds init error: $e');
    }
  }

  void _loadInterstitial() {
    if (!_initialized || !_isSupportedPlatform) return;
    try {
      UnityAds.load(
        placementId: interstitialPlacementId,
        onComplete: (_) {
          _interstitialLoaded = true;
        },
        onFailed: (_, error, message) {
          _interstitialLoaded = false;
          debugPrint('UnityAds interstitial load failed ($error): $message');
        },
      );
    } catch (e) {
      _interstitialLoaded = false;
      debugPrint('UnityAds interstitial load error: $e');
    }
  }

  void _loadRewarded() {
    if (!_initialized || !_isSupportedPlatform) return;
    try {
      UnityAds.load(
        placementId: rewardedPlacementId,
        onComplete: (_) {
          _rewardedLoaded = true;
        },
        onFailed: (_, error, message) {
          _rewardedLoaded = false;
          debugPrint('UnityAds rewarded load failed ($error): $message');
        },
      );
    } catch (e) {
      _rewardedLoaded = false;
      debugPrint('UnityAds rewarded load error: $e');
    }
  }

  /// Shows a Unity rewarded video ad (`Rewarded_iOS`).
  ///
  /// Returns `true` only when the user finishes watching the ad completely.
  @override
  Future<bool> show(BuildContext context) async {
    if (!_config.rewardedEnabled) {
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Reward videos are temporarily unavailable.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return false;
    }
    if (!_isSupportedPlatform || _showingAd) return false;
    if (!_initialized) {
      init();
      return false;
    }
    if (!_rewardedLoaded) {
      _loadRewarded();
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Reward video is loading. Please try again in a moment.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return false;
    }

    _showingAd = true;
    _rewardedLoaded = false;
    final completer = Completer<bool>();

    void finish(bool rewarded) {
      _showingAd = false;
      if (!completer.isCompleted) {
        completer.complete(rewarded);
      }
      _loadRewarded();
    }

    try {
      await UnityAds.showVideoAd(
        placementId: rewardedPlacementId,
        onComplete: (_) => finish(true),
        onSkipped: (_) => finish(false),
        onFailed: (_, error, message) {
          debugPrint('UnityAds rewarded show failed ($error): $message');
          finish(false);
        },
      );
    } catch (e) {
      debugPrint('UnityAds rewarded show error: $e');
      finish(false);
    }

    return completer.future.timeout(
      const Duration(seconds: 90),
      onTimeout: () {
        _showingAd = false;
        _loadRewarded();
        return false;
      },
    );
  }

  /// Shows a Unity interstitial ad (`Interstitial_iOS`) when ready.
  @override
  Future<void> showInterstitial() async {
    if (!_config.interstitialEnabled) return;
    if (!_isSupportedPlatform || _showingAd) return;
    final last = _lastInterstitialShownAt;
    if (last != null && _config.minSecondsBetweenInterstitials > 0) {
      final elapsed = DateTime.now().difference(last).inSeconds;
      if (elapsed < _config.minSecondsBetweenInterstitials) return;
    }
    if (!_initialized) {
      init();
      return;
    }
    if (!_interstitialLoaded) {
      _loadInterstitial();
      return;
    }

    _showingAd = true;
    _interstitialLoaded = false;
    _lastInterstitialShownAt = DateTime.now();
    final completer = Completer<void>();

    void finish() {
      _showingAd = false;
      if (!completer.isCompleted) {
        completer.complete();
      }
      _loadInterstitial();
    }

    try {
      await UnityAds.showVideoAd(
        placementId: interstitialPlacementId,
        onComplete: (_) => finish(),
        onSkipped: (_) => finish(),
        onFailed: (_, error, message) {
          debugPrint('UnityAds interstitial show failed ($error): $message');
          finish();
        },
      );
    } catch (e) {
      debugPrint('UnityAds interstitial show error: $e');
      finish();
    }

    await completer.future.timeout(
      const Duration(seconds: 60),
      onTimeout: () {
        _showingAd = false;
        _loadInterstitial();
      },
    );
  }
}
