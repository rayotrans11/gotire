import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/panel.dart';

/// Rewarded ad abstraction so a real ad SDK can replace FakeRewardedAd later.
abstract class RewardedAd {
  Future<bool> show(BuildContext context);
}

/// Offline 3-second countdown dialog that simulates watching a rewarded video.
class FakeRewardedAd implements RewardedAd {
  const FakeRewardedAd();

  @override
  Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _FakeAdDialog(),
    );
    return result == true;
  }
}

class _FakeAdDialog extends StatefulWidget {
  const _FakeAdDialog();

  @override
  State<_FakeAdDialog> createState() => _FakeAdDialogState();
}

class _FakeAdDialogState extends State<_FakeAdDialog> {
  int _remaining = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_remaining <= 1) {
        t.cancel();
        Navigator.of(context).pop(true);
      } else {
        setState(() => _remaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: GamePanel(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.panelInset,
                border: Border.all(color: AppTheme.panelBorder, width: 3),
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: AppTheme.panelBorder,
                size: 44,
              ),
            ),
            const SizedBox(height: 14),
            const OutlinedText('REWARD VIDEO', fontSize: 22),
            const SizedBox(height: 8),
            Text(
              'Reward in $_remaining s...',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: (3 - _remaining) / 3.0,
              minHeight: 10,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: AppTheme.panelInset,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.panelBorder),
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: () {
                _timer?.cancel();
                Navigator.of(context).pop(false);
              },
              child: const Text(
                'Skip (no reward)',
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
