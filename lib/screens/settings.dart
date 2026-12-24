import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../state/game_state.dart';
import '../widgets/chunky_button.dart';
import '../widgets/panel.dart';

class SettingsDialog extends StatelessWidget {
  const SettingsDialog({super.key});

  void _confirmReset(BuildContext context, GameState gs) {
    showDialog<void>(
      context: context,
      builder: (ctx) => InterstitialScope(
        enabled: false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: GamePanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const OutlinedText('RESET PROGRESS?', fontSize: 22),
              const SizedBox(height: 10),
              const Text(
                'All coins, gears, gems, tires, upgrades, and records will be cleared.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: ChunkyButton.positive(
                      height: 46,
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const OutlinedText('CANCEL', fontSize: 15),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChunkyButton(
                      height: 46,
                      topColor: const Color(0xFFFF6E63),
                      color: AppTheme.danger,
                      shadowColor: AppTheme.dangerShadow,
                      onPressed: () async {
                        await gs.resetProgress();
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      child: const OutlinedText('RESET', fontSize: 15),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();

    return InterstitialScope(
      enabled: false,
      child: Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: GamePanel(
              padding: const EdgeInsets.fromLTRB(18, 36, 18, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ToggleRow(
                    icon: gs.soundEnabled
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    label: 'SOUND',
                    enabled: gs.soundEnabled,
                    onTap: gs.toggleSound,
                  ),
                  const SizedBox(height: 12),
                  _ToggleRow(
                    icon: gs.vibrationEnabled
                        ? Icons.vibration_rounded
                        : Icons.smartphone_rounded,
                    label: 'VIBRATION',
                    enabled: gs.vibrationEnabled,
                    onTap: gs.toggleVibration,
                  ),
                  const SizedBox(height: 12),
                  ChunkyButton.gold(
                    width: double.infinity,
                    height: 46,
                    onPressed: () {
                      gs.replayTutorial();
                      Navigator.of(context).pop();
                    },
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.help_outline_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        OutlinedText(
                          'TUTORIAL',
                          fontSize: 16,
                          strokeWidth: 3,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ChunkyButton(
                    width: double.infinity,
                    height: 48,
                    topColor: const Color(0xFFFF6E63),
                    color: AppTheme.danger,
                    shadowColor: AppTheme.dangerShadow,
                    onPressed: () => _confirmReset(context, gs),
                    child: const OutlinedText(
                      'RESET PROGRESS',
                      fontSize: 16,
                      strokeWidth: 3,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(
            top: 0,
            child: RibbonBanner(
              text: 'SETTINGS',
              topColor: AppTheme.goldTop,
              bottomColor: AppTheme.gold,
              shadowColor: AppTheme.goldShadow,
              fontSize: 18,
            ),
          ),
          Positioned(
            top: -4,
            right: -4,
            child: CloseXButton(
              onPressed: () {
                gs.audio.playButton();
                Navigator.of(context).pop();
              },
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InsetCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(width: 12),
          OutlinedText(label, fontSize: 16, strokeWidth: 2.8),
          const Spacer(),
          ChunkyButton(
            width: 72,
            height: 36,
            padding: EdgeInsets.zero,
            topColor: enabled ? AppTheme.positiveTop : AppTheme.disabledTop,
            color: enabled ? AppTheme.positive : AppTheme.disabled,
            shadowColor:
                enabled ? AppTheme.positiveShadow : AppTheme.disabledShadow,
            onPressed: onTap,
            child: OutlinedText(
              enabled ? 'ON' : 'OFF',
              fontSize: 13,
              strokeWidth: 2.5,
            ),
          ),
        ],
      ),
    );
  }
}
