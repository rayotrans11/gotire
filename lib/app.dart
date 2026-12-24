import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'screens/home.dart';
import 'screens/loading.dart';
import 'services/ad_config_service.dart';
import 'services/audio.dart';
import 'services/storage.dart';
import 'services/unity_ads_service.dart';
import 'state/game_state.dart';

class GoTireApp extends StatefulWidget {
  final GameState? injectedState;

  const GoTireApp({super.key, this.injectedState});

  @override
  State<GoTireApp> createState() => _GoTireAppState();
}

class _GoTireAppState extends State<GoTireApp> with WidgetsBindingObserver {
  late final GameState _state;
  late final bool _ownsState;
  AdConfigService? _adConfigService;
  UnityAdsService? _unityAds;
  bool _ready = false;
  double _loadProgress = 0.0;
  String _loadStatus = 'Starting Go Tire...';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.injectedState != null) {
      _state = widget.injectedState!;
      _ownsState = false;
      _ready = true;
    } else {
      final adConfigService = AdConfigService();
      final unityAds = UnityAdsService();
      _adConfigService = adConfigService;
      _unityAds = unityAds;
      _state = GameState(
        storage: StorageService(),
        audio: AudioService(),
        rewardedAd: unityAds,
        interstitialAd: unityAds,
      );
      _ownsState = true;
      _bootstrap(adConfigService, unityAds);
    }
  }

  Future<void> _refreshAdConfig() async {
    final service = _adConfigService;
    if (service == null) return;
    final config = await service.refresh();
    _unityAds?.updateConfig(config);
    _state.updateAdConfig(config);
  }

  Future<void> _bootstrap(
    AdConfigService adConfigService,
    UnityAdsService unityAds,
  ) async {
    void updateProgress(double progress, String status) {
      if (!mounted) return;
      setState(() {
        _loadProgress = progress;
        _loadStatus = status;
      });
    }

    updateProgress(0.22, 'Loading audio...');
    await _state.audio.init();
    await Future<void>.delayed(const Duration(milliseconds: 300));

    updateProgress(0.50, 'Loading progress...');
    await _state.init();
    await Future<void>.delayed(const Duration(milliseconds: 300));

    updateProgress(0.75, 'Checking ad settings...');
    final config = await adConfigService.refresh();
    unityAds.updateConfig(config);
    _state.updateAdConfig(config);

    updateProgress(0.90, 'Preparing track...');
    unityAds.init();
    await Future<void>.delayed(const Duration(milliseconds: 300));

    updateProgress(1.0, 'Ready!');
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (mounted) setState(() => _ready = true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _state.saveNow();
      _state.audio.stopRollLoop();
    } else if (state == AppLifecycleState.resumed) {
      _state.refreshTimers();
      _refreshAdConfig();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsState) {
      _state.audio.dispose();
      _state.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<GameState>.value(
      value: _state,
      child: MaterialApp(
        title: 'Go Tire',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 360),
          child: _ready
              ? const HomeScreen(key: ValueKey<String>('home'))
              : LoadingScreen(
                  key: const ValueKey<String>('loading'),
                  progress: _loadProgress,
                  statusText: _loadStatus,
                ),
        ),
      ),
    );
  }
}
