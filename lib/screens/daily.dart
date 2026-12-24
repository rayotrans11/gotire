import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/balance.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/daily_task.dart';
import '../state/game_state.dart';
import '../widgets/chunky_button.dart';
import '../widgets/currency_chip.dart';
import '../widgets/panel.dart';

/// Daily Task screen matching screenshot 5: blue backdrop, golden back button,
/// purple "DAILY TASK" ribbon, midnight countdown, AP progress chests at
/// 25/50/75/100% (20, 30, 50, 100 gems), and glossy blue task cards.
class DailyScreen extends StatefulWidget {
  const DailyScreen({super.key});

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  IconData _iconForTask(DailyTaskId id) {
    switch (id) {
      case DailyTaskId.watchVideos:
        return Icons.ondemand_video_rounded;
      case DailyTaskId.totalDistance:
        return Icons.flag_rounded;
      case DailyTaskId.buyUpgrades:
        return Icons.upgrade_rounded;
      case DailyTaskId.mergeTires:
        return Icons.autorenew_rounded;
      case DailyTaskId.playTime:
        return Icons.alarm_rounded;
      case DailyTaskId.smashObstacles:
        return Icons.bolt_rounded;
    }
  }

  Color _accentForTask(DailyTaskId id) {
    switch (id) {
      case DailyTaskId.watchVideos:
        return const Color(0xFF4FC3F7);
      case DailyTaskId.totalDistance:
        return const Color(0xFFFFCA28);
      case DailyTaskId.buyUpgrades:
        return const Color(0xFF66BB6A);
      case DailyTaskId.mergeTires:
        return const Color(0xFFFF9800);
      case DailyTaskId.playTime:
        return const Color(0xFFAB47BC);
      case DailyTaskId.smashObstacles:
        return const Color(0xFFEF5350);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();
    final remaining = Fmt.secondsUntilLocalMidnight(DateTime.now());
    final daily = gs.daily;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0A4E94), Color(0xFF082E63)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar: back button + currency chips.
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  children: [
                    ChunkyButton.gold(
                      width: 44,
                      height: 44,
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        gs.audio.playButton();
                        Navigator.of(context).pop();
                      },
                      child: const Icon(
                        Icons.chevron_left_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const Spacer(),
                    CurrencyChip(
                      kind: CurrencyIconKind.coin,
                      value: Fmt.compact(gs.coins),
                    ),
                    const SizedBox(width: 8),
                    CurrencyChip(
                      kind: CurrencyIconKind.gem,
                      value: Fmt.compact(gs.gems),
                    ),
                  ],
                ),
              ),

              // Main panel with overlapping purple "DAILY TASK" ribbon banner.
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 24, 14, 14),
                      child: GamePanel(
                        padding: const EdgeInsets.fromLTRB(12, 30, 12, 12),
                        child: Column(
                          children: [
                            // Countdown timer pill.
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.chipBg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                'TIME REMAINING: ${Fmt.hhmmss(remaining)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // AP Chest bar inset card.
                            InsetCard(
                              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                              child: Column(
                                children: [
                                  const OutlinedText(
                                    'GET ENOUGH AP TO OPEN THE CHEST!',
                                    fontSize: 11,
                                    strokeWidth: 2.2,
                                  ),
                                  const SizedBox(height: 10),
                                  _ApChestBar(
                                    ap: daily.ap,
                                    daily: daily,
                                    onClaimChest: (threshold) {
                                      gs.onUiButtonPressed();
                                      gs.claimChest(threshold);
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Scrollable daily task cards.
                            Expanded(
                              child: ListView.separated(
                                itemCount: DailyTaskDef.all.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, idx) {
                                  final def = DailyTaskDef.all[idx];
                                  final prog =
                                      daily.getProgress(def.id).clamp(0, def.goal);
                                  final claimed = daily.isClaimed(def.id);
                                  final ready = daily.isReady(def.id);

                                  return _TaskCard(
                                    def: def,
                                    progress: prog,
                                    claimed: claimed,
                                    ready: ready,
                                    icon: _iconForTask(def.id),
                                    accent: _accentForTask(def.id),
                                    onAction: () async {
                                      if (ready) {
                                        gs.claimTask(def.id);
                                      } else if (def.id ==
                                              DailyTaskId.watchVideos &&
                                          !claimed) {
                                        final ok =
                                            await gs.rewardedAd.show(context);
                                        if (ok) gs.recordVideoWatched();
                                      } else {
                                        gs.audio.playButton();
                                        Navigator.of(context).pop();
                                      }
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Purple curved banner ribbon.
                    const Positioned(
                      top: 2,
                      child: RibbonBanner(
                        text: 'DAILY TASK',
                        topColor: AppTheme.purpleTop,
                        bottomColor: AppTheme.purple,
                        shadowColor: AppTheme.purpleShadow,
                        fontSize: 20,
                        horizontalPadding: 32,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApChestBar extends StatelessWidget {
  final int ap;
  final DailyProgress daily;
  final void Function(int threshold) onClaimChest;

  const _ApChestBar({
    required this.ap,
    required this.daily,
    required this.onClaimChest,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = (ap / 100.0).clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              children: [
                const CurrencyIcon(kind: CurrencyIconKind.apBolt, size: 30),
                Text(
                  '$ap%',
                  style: const TextStyle(
                    color: AppTheme.apYellow,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            for (int i = 0; i < Balance.chestThresholds.length; i++)
              _ChestNode(
                threshold: Balance.chestThresholds[i],
                gemReward: Balance.chestGemRewards[i],
                claimed: daily.isChestClaimed(Balance.chestThresholds[i]),
                ready: daily.isChestReady(Balance.chestThresholds[i]),
                onTap: () => onClaimChest(Balance.chestThresholds[i]),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 12,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF042230),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.white24, width: 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: FractionallySizedBox(
              widthFactor: ratio,
              alignment: Alignment.centerLeft,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFD83B), Color(0xFFFF9800)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChestNode extends StatelessWidget {
  final int threshold;
  final int gemReward;
  final bool claimed;
  final bool ready;
  final VoidCallback onTap;

  const _ChestNode({
    required this.threshold,
    required this.gemReward,
    required this.claimed,
    required this.ready,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: ready ? onTap : null,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: claimed
                        ? [const Color(0xFF687684), const Color(0xFF3E4852)]
                        : [const Color(0xFFC87424), const Color(0xFF7D3D08)],
                  ),
                  border: Border.all(
                    color: ready ? const Color(0xFFFFF59D) : AppTheme.panelBorder,
                    width: ready ? 3 : 2,
                  ),
                ),
                child: Icon(
                  claimed ? Icons.check_rounded : Icons.card_giftcard_rounded,
                  color: claimed ? Colors.white60 : AppTheme.goldTop,
                  size: 22,
                ),
              ),
              if (ready)
                Positioned(
                  top: -5,
                  right: -5,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: AppTheme.danger,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '$threshold%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            '+$gemReward',
            style: const TextStyle(
              color: Color(0xFFE08BFF),
              fontSize: 9,
              fontWeight: FontWeight.w800,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  final DailyTaskDef def;
  final int progress;
  final bool claimed;
  final bool ready;
  final IconData icon;
  final Color accent;
  final VoidCallback onAction;

  const _TaskCard({
    required this.def,
    required this.progress,
    required this.claimed,
    required this.ready,
    required this.icon,
    required this.accent,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final frac = (progress / def.goal).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3992C2), Color(0xFF1F6A9A)],
        ),
        border: Border.all(
          color: ready ? AppTheme.panelBorder : const Color(0xFF6BC4F0),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent, width: 2),
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OutlinedText(
                  def.title,
                  fontSize: 12,
                  strokeWidth: 2.4,
                  textAlign: TextAlign.left,
                ),
                const SizedBox(height: 4),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      height: 15,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A2B40),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: FractionallySizedBox(
                          widthFactor: frac,
                          alignment: Alignment.centerLeft,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: ready || claimed
                                    ? [
                                        const Color(0xFFFFD84D),
                                        const Color(0xFFFF8C00),
                                      ]
                                    : [
                                        const Color(0xFFFFCA28),
                                        const Color(0xFFFF9800),
                                      ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Text(
                      '$progress/${def.goal}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        shadows: [
                          Shadow(
                            color: Colors.black,
                            offset: Offset(0, 1),
                            blurRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const CurrencyIcon(kind: CurrencyIconKind.apBolt, size: 14),
                    const SizedBox(width: 2),
                    Text(
                      '+${def.apReward}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const CurrencyIcon(kind: CurrencyIconKind.gem, size: 14),
                    const SizedBox(width: 2),
                    Text(
                      '+${def.gemReward}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 86,
            child: claimed
                ? ChunkyButton(
                    height: 40,
                    padding: EdgeInsets.zero,
                    onPressed: null,
                    child: const OutlinedText(
                      'DONE',
                      fontSize: 12,
                      strokeWidth: 2.2,
                    ),
                  )
                : ready
                    ? ChunkyButton.primary(
                        height: 42,
                        padding: EdgeInsets.zero,
                        onPressed: onAction,
                        child: const OutlinedText(
                          'CLAIM',
                          fontSize: 13,
                          strokeWidth: 2.5,
                        ),
                      )
                    : ChunkyButton.positive(
                        height: 42,
                        padding: EdgeInsets.zero,
                        countForInterstitial:
                            def.id != DailyTaskId.watchVideos,
                        onPressed: onAction,
                        child: OutlinedText(
                          def.id == DailyTaskId.watchVideos
                              ? 'WATCH'
                              : 'TO FINISH',
                          fontSize: 11,
                          strokeWidth: 2.4,
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
