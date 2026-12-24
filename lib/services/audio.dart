import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Plays original synthesized WAV sound effects and triggers haptic feedback.
class AudioService {
  bool soundEnabled = true;
  bool vibrationEnabled = true;

  AudioPlayer? _sfx;
  AudioPlayer? _roll;
  bool _rollActive = false;

  Future<void> init() async {
    try {
      _sfx ??= AudioPlayer();
      _roll ??= AudioPlayer();
      await _roll?.setReleaseMode(ReleaseMode.loop);
      await _roll?.setVolume(0.32);
      await _sfx?.setVolume(0.75);
    } catch (_) {
      // Gracefully ignore audio backend errors on headless tests.
    }
  }

  Future<void> _play(String file) async {
    if (!soundEnabled || _sfx == null) return;
    try {
      await _sfx!.stop();
      await _sfx!.play(AssetSource('audio/$file'));
    } catch (_) {
      // Ignore missing/unsupported platform audio device.
    }
  }

  void playLaunch() {
    _play('launch.wav');
    hapticMedium();
  }

  void playSmallHit() {
    _play('small_hit.wav');
    hapticLight();
  }

  void playBigHit() {
    _play('big_hit.wav');
    hapticHeavy();
  }

  void playCoin() => _play('coin.wav');

  void playMerge() {
    _play('merge.wav');
    hapticMedium();
  }

  void playButton() {
    _play('button.wav');
    hapticSelection();
  }

  void playRecord() {
    _play('record.wav');
    hapticHeavy();
  }

  Future<void> startRollLoop() async {
    if (!soundEnabled || _rollActive || _roll == null) return;
    _rollActive = true;
    try {
      await _roll!.play(AssetSource('audio/roll.wav'));
    } catch (_) {
      _rollActive = false;
    }
  }

  Future<void> stopRollLoop() async {
    if (!_rollActive || _roll == null) return;
    _rollActive = false;
    try {
      await _roll!.stop();
    } catch (_) {}
  }

  void setSoundEnabled(bool enabled) {
    soundEnabled = enabled;
    if (!enabled) {
      stopRollLoop();
    }
  }

  void hapticLight() {
    if (!vibrationEnabled) return;
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  void hapticMedium() {
    if (!vibrationEnabled) return;
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  void hapticHeavy() {
    if (!vibrationEnabled) return;
    try {
      HapticFeedback.heavyImpact();
    } catch (_) {}
  }

  void hapticSelection() {
    if (!vibrationEnabled) return;
    try {
      HapticFeedback.selectionClick();
    } catch (_) {}
  }

  void dispose() {
    _sfx?.dispose();
    _roll?.dispose();
  }
}
