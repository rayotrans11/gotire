import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remote-controllable ad configuration matching `config/ad_config.json`.
class AdConfig {
  final int clicksToShowAd;
  final bool interstitialEnabled;
  final bool rewardedEnabled;
  final int minSecondsBetweenInterstitials;
  final int version;

  const AdConfig({
    this.clicksToShowAd = 4,
    this.interstitialEnabled = true,
    this.rewardedEnabled = true,
    this.minSecondsBetweenInterstitials = 15,
    this.version = 1,
  });

  factory AdConfig.defaults() => const AdConfig();

  factory AdConfig.fromJson(Map<String, dynamic> json) {
    int readInt(String key, int fallback, {int min = 0}) {
      final raw = json[key];
      if (raw is num) {
        final v = raw.toInt();
        return v < min ? min : v;
      }
      return fallback;
    }

    bool readBool(String key, bool fallback) {
      final raw = json[key];
      return raw is bool ? raw : fallback;
    }

    return AdConfig(
      clicksToShowAd: readInt('clicks_to_show_ad', 4, min: 1),
      interstitialEnabled: readBool('interstitial_enabled', true),
      rewardedEnabled: readBool('rewarded_enabled', true),
      minSecondsBetweenInterstitials:
          readInt('min_seconds_between_interstitials', 15, min: 0),
      version: readInt('version', 1, min: 1),
    );
  }

  static AdConfig? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AdConfig.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'clicks_to_show_ad': clicksToShowAd,
        'interstitial_enabled': interstitialEnabled,
        'rewarded_enabled': rewardedEnabled,
        'min_seconds_between_interstitials': minSecondsBetweenInterstitials,
        'version': version,
      };

  String toJsonString() => jsonEncode(toJson());
}

/// Fetches and caches `config/ad_config.json` from GitHub so ads can be
/// toggled and tuned without shipping an app update.
class AdConfigService {
  static const String defaultRemoteUrl =
      'https://raw.githubusercontent.com/rayotrans11/gotire/main/config/ad_config.json';
  static const String _cacheKey = 'go_tire_ad_config_v1';

  final String remoteUrl;
  final Future<String?> Function(String url)? _fetcher;
  AdConfig _current = AdConfig.defaults();

  AdConfigService({
    this.remoteUrl = defaultRemoteUrl,
    Future<String?> Function(String url)? fetcher,
  }) : _fetcher = fetcher;

  AdConfig get current => _current;

  /// Loads the last cached config from SharedPreferences (if any).
  Future<AdConfig> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final parsed = AdConfig.tryParse(prefs.getString(_cacheKey));
      if (parsed != null) {
        _current = parsed;
      }
    } catch (_) {
      // Keep current/default config on storage errors.
    }
    return _current;
  }

  /// Fetches the latest remote JSON config, caches it locally on success,
  /// and safely falls back to the cached/default config on any error.
  Future<AdConfig> refresh() async {
    await loadCached();
    final fetcher = _fetcher;
    final raw = await (fetcher != null
        ? fetcher(remoteUrl)
        : _defaultHttpFetch(remoteUrl));
    final parsed = AdConfig.tryParse(raw);
    if (parsed != null) {
      _current = parsed;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, parsed.toJsonString());
      } catch (_) {}
    }
    return _current;
  }

  static Future<String?> _defaultHttpFetch(String url) async {
    if (kIsWeb) return null;
    HttpClient? client;
    try {
      final uri = Uri.parse(url);
      client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 5));
      req.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final res = await req.close().timeout(const Duration(seconds: 5));
      if (res.statusCode != HttpStatus.ok) return null;
      return await res.transform(utf8.decoder).join().timeout(
            const Duration(seconds: 5),
          );
    } catch (e) {
      debugPrint('AdConfig fetch failed: $e');
      return null;
    } finally {
      client?.close(force: true);
    }
  }
}
