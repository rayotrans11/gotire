import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/balance.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../engine/physics.dart';
import '../render/world_painter.dart';
import '../state/game_state.dart';
import '../widgets/chunky_button.dart';
import '../widgets/currency_chip.dart';
import '../widgets/panel.dart';
import '../widgets/tutorial_overlay.dart';
import 'daily.dart';
import 'merge.dart';
import 'play.dart';
import 'settings.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TirePhysics _previewPhysics;
  late final AnimationController _hintAnim;
  int _seed = 101;

  // Keys used by the first-time UI tutorial spotlight.
  final GlobalKey _playKey = GlobalKey();
  final GlobalKey _mergeKey = GlobalKey();
  final GlobalKey _dailyKey = GlobalKey();
  final GlobalKey _upgradesKey = GlobalKey();
  final GlobalKey _energyKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _previewPhysics = TirePhysics(seed: _seed);
    _hintAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _hintAnim.dispose();
    super.dispose();
  }

  void _launchPlay(GameState gs) {
    gs.audio.playButton();
    if (!gs.tryStartRun()) {
      _showOutOfEnergyDialog(gs);
      return;
    }
    final nextSeed = DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF;
    Navigator.of(context)
        .push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, __, ___) => PlayScreen(seed: nextSeed),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    )
        .then((_) {
      if (!mounted) return;
      setState(() {
        _seed = nextSeed;
        _previewPhysics.resetForRun(
          seed: _seed,
          tier: gs.highestTier,
          powerLvl: gs.powerLvl,
          gripLvl: gs.gripLvl,
        );
      });
    });
  }

  void _showOutOfEnergyDialog(GameState gs) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GamePanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CurrencyIcon(kind: CurrencyIconKind.energy, size: 54),
              const SizedBox(height: 10),
              const OutlinedText('OUT OF ENERGY', fontSize: 22),
              const SizedBox(height: 8),
              Text(
                'Next energy in ${Fmt.mmss(gs.secondsToNextEnergy())}',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 16),
              ChunkyButton.positive(
                width: double.infinity,
                onPressed: gs.gems >= Balance.energyRefillGemCost
                    ? () {
                        gs.refillEnergyWithGems();
                        Navigator.of(ctx).pop();
                      }
                    : null,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const OutlinedText('REFILL', fontSize: 16),
                    const SizedBox(width: 8),
                    const CurrencyIcon(kind: CurrencyIconKind.gem, size: 20),
                    const SizedBox(width: 4),
                    OutlinedText('${Balance.energyRefillGemCost}', fontSize: 16),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  gs.onUiButtonPressed();
                  Navigator.of(ctx).pop();
                },
                child: const Text(
                  'WAIT',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openMerge(GameState gs) {
    gs.audio.playButton();
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.58),
      builder: (_) => const MergeDialog(),
    );
  }

  void _openDaily(GameState gs) {
    gs.audio.playButton();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DailyScreen()),
    );
  }

  void _openSettings(GameState gs) {
    gs.audio.playButton();
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => const SettingsDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();
    final nextSec = gs.secondsToNextEnergy();

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Live 3D snowy slingshot world behind the UI.
          CustomPaint(
            painter: WorldPainter(
              physics: _previewPhysics,
              tireTier: gs.equippedTire,
              showSlingshot: true,
            ),
            size: Size.infinite,
          ),

          // Main safe-area overlay HUD.
          SafeArea(
            child: Column(
              children: [
                // Top currency & settings bar.
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CurrencyChip(
                            kind: CurrencyIconKind.coin,
                            value: Fmt.compact(gs.coins),
                          ),
                          const SizedBox(width: 6),
                          CurrencyChip(
                            kind: CurrencyIconKind.gem,
                            value: Fmt.compact(gs.gems),
                          ),
                          const SizedBox(width: 6),
                          CurrencyChip(
                            kind: CurrencyIconKind.gear,
                            value: Fmt.compact(gs.gears),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => _openSettings(gs),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppTheme.chipBg,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.settings_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          KeyedSubtree(
                            key: _energyKey,
                            child: CurrencyChip(
                              kind: CurrencyIconKind.energy,
                              value: '${gs.energy}/${Balance.maxEnergy}',
                              subLabel: gs.energy >= Balance.maxEnergy
                                  ? 'FULL'
                                  : Fmt.mmss(nextSec),
                              onAdd: gs.energy < Balance.maxEnergy
                                  ? () => _showOutOfEnergyDialog(gs)
                                  : null,
                            ),
                          ),
                          const Spacer(),
                          if (gs.bestDistance > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.chipBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppTheme.panelBorder.withValues(alpha: 0.65),
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                'BEST ${gs.bestDistance.round()}m',
                                style: const TextStyle(
                                  color: AppTheme.panelBorder,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Middle area: floating side buttons (Daily & Merge) + title/aim prompt.
                Expanded(
                  child: Stack(
                    children: [
                      // Title logo at upper sky region.
                      Positioned(
                        top: 10,
                        left: 0,
                        right: 0,
                        child: Column(
                          children: [
                            const OutlinedText(
                              'GO TIRE',
                              fontSize: 38,
                              color: AppTheme.panelBorder,
                              strokeColor: Color(0xFF4F2800),
                              strokeWidth: 5.5,
                              shadowOffsetY: 3.5,
                              letterSpacing: 1.4,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.chipBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'TIER ${gs.highestTier} • ${gs.equippedTire.name.toUpperCase()}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Right side floating buttons: Daily & Merge.
                      Positioned(
                        right: 10,
                        top: 76,
                        child: Column(
                          children: [
                            _SideMenuButton(
                              key: _mergeKey,
                              label: 'MERGE',
                              icon: Icons.autorenew_rounded,
                              topColor: const Color(0xFFFFD859),
                              bottomColor: const Color(0xFFF09800),
                              shadowColor: const Color(0xFF9C5D00),
                              showDot: gs.hasMergeAvailable,
                              onTap: () => _openMerge(gs),
                            ),
                            const SizedBox(height: 14),
                            _SideMenuButton(
                              key: _dailyKey,
                              label: 'DAILY',
                              icon: Icons.calendar_today_rounded,
                              topColor: const Color(0xFFBA68FF),
                              bottomColor: const Color(0xFF7D2CE0),
                              shadowColor: const Color(0xFF4A1391),
                              showDot: gs.hasDailyClaimable,
                              onTap: () => _openDaily(gs),
                            ),
                          ],
                        ),
                      ),

                      // Center glossy "DRAG TO AIM" + arrow + animated hand + TAP TO PLAY.
                      Center(
                        child: GestureDetector(
                          onTap: () {
                            gs.onUiButtonPressed();
                            _launchPlay(gs);
                          },
                          behavior: HitTestBehavior.translucent,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(height: 44),
                              const OutlinedText(
                                'DRAG TO AIM',
                                fontSize: 22,
                                color: Color(0xFFFFC83D),
                                strokeColor: Color(0xFF3E2200),
                                strokeWidth: 4.5,
                              ),
                              const SizedBox(height: 6),
                              AnimatedBuilder(
                                animation: _hintAnim,
                                builder: (_, __) {
                                  final dx = math.sin(_hintAnim.value * math.pi) * 28 - 14;
                                  return SizedBox(
                                    width: 210,
                                    height: 62,
                                    child: Stack(
                                      alignment: Alignment.topCenter,
                                      clipBehavior: Clip.none,
                                      children: [
                                        CustomPaint(
                                          size: const Size(190, 32),
                                          painter: _ChevronArrowPainter(),
                                        ),
                                        Positioned(
                                          top: 14,
                                          left: 88 + dx,
                                          child: const Icon(
                                            Icons.pan_tool_alt_rounded,
                                            size: 46,
                                            color: Colors.white,
                                            shadows: [
                                              Shadow(
                                                color: Colors.black87,
                                                offset: Offset(0, 3),
                                                blurRadius: 4,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              ChunkyButton.primary(
                                key: _playKey,
                                width: 196,
                                height: 50,
                                onPressed: () => _launchPlay(gs),
                                child: const OutlinedText(
                                  'TAP TO PLAY',
                                  fontSize: 20,
                                  strokeWidth: 4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom row: Power, Grip, Income upgrade cards.
                Padding(
                  key: _upgradesKey,
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: _UpgradeCard(
                          title: 'POWER',
                          icon: Icons.bolt_rounded,
                          level: gs.powerLvl,
                          cost: gs.upgradeCost(UpgradeKind.power),
                          affordable: gs.canAffordUpgrade(UpgradeKind.power),
                          onTap: () => gs.buyUpgrade(UpgradeKind.power),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _UpgradeCard(
                          title: 'GRIP',
                          icon: Icons.tire_repair_rounded,
                          level: gs.gripLvl,
                          cost: gs.upgradeCost(UpgradeKind.grip),
                          affordable: gs.canAffordUpgrade(UpgradeKind.grip),
                          onTap: () => gs.buyUpgrade(UpgradeKind.grip),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _UpgradeCard(
                          title: 'INCOME',
                          icon: Icons.monetization_on_rounded,
                          level: gs.incomeLvl,
                          cost: gs.upgradeCost(UpgradeKind.income),
                          affordable: gs.canAffordUpgrade(UpgradeKind.income),
                          onTap: () => gs.buyUpgrade(UpgradeKind.income),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // First-time interactive UI tutorial overlay.
          if (!gs.hasSeenTutorial)
            TutorialOverlay(
              steps: [
                TutorialStep(
                  title: 'AIM & LAUNCH',
                  description:
                      'Tap here to enter the slingshot! Drag sideways to aim, pull down to charge power, and release to smash down the road.',
                  icon: Icons.pan_tool_alt_rounded,
                  accentColor: AppTheme.primary,
                  targetKey: _playKey,
                  preferAbove: true,
                ),
                TutorialStep(
                  title: 'UPGRADE STATS',
                  description:
                      'Spend coins on POWER, GRIP, and INCOME to launch faster, roll farther, and earn bigger rewards every run.',
                  icon: Icons.bolt_rounded,
                  accentColor: AppTheme.positive,
                  targetKey: _upgradesKey,
                  preferAbove: true,
                ),
                TutorialStep(
                  title: 'MERGE TIRES',
                  description:
                      'Buy tires with gears and drag two of the same tier together to evolve into stronger tires up to Tier 10!',
                  icon: Icons.autorenew_rounded,
                  accentColor: AppTheme.gold,
                  targetKey: _mergeKey,
                ),
                TutorialStep(
                  title: 'DAILY REWARDS',
                  description:
                      'Complete daily tasks to earn gems and open AP bonus chests. Gems can refill your energy anytime!',
                  icon: Icons.card_giftcard_rounded,
                  accentColor: AppTheme.purple,
                  targetKey: _dailyKey,
                ),
                TutorialStep(
                  title: 'ENERGY BAR',
                  description:
                      'Each run uses 1 energy. It refills +1 every 5 minutes automatically—even while the game is closed!',
                  icon: Icons.favorite_rounded,
                  accentColor: AppTheme.energyRed,
                  targetKey: _energyKey,
                ),
              ],
              onComplete: gs.completeTutorial,
            ),
        ],
      ),
    );
  }
}

class _SideMenuButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color topColor;
  final Color bottomColor;
  final Color shadowColor;
  final bool showDot;
  final VoidCallback onTap;

  const _SideMenuButton({
    super.key,
    required this.label,
    required this.icon,
    required this.topColor,
    required this.bottomColor,
    required this.shadowColor,
    required this.showDot,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ChunkyButton(
          width: 66,
          height: 62,
          borderRadius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          topColor: topColor,
          color: bottomColor,
          shadowColor: shadowColor,
          borderColor: AppTheme.panelBorderHighlight,
          onPressed: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 26),
              const SizedBox(height: 1),
              OutlinedText(label, fontSize: 10, strokeWidth: 2.5),
            ],
          ),
        ),
        if (showDot)
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: AppTheme.danger,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Center(
                child: Text(
                  '!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _UpgradeCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final int level;
  final int cost;
  final bool affordable;
  final VoidCallback onTap;

  const _UpgradeCard({
    required this.title,
    required this.icon,
    required this.level,
    required this.cost,
    required this.affordable,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChunkyButton(
      height: 76,
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      topColor: affordable ? AppTheme.positiveTop : const Color(0xFF4F6B75),
      color: affordable ? AppTheme.positive : const Color(0xFF334952),
      shadowColor: affordable ? AppTheme.positiveShadow : const Color(0xFF1E2D33),
      borderColor: affordable ? AppTheme.panelBorder : Colors.white24,
      borderWidth: 2.2,
      onPressed: affordable ? onTap : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 3),
              Flexible(
                child: OutlinedText(
                  title,
                  fontSize: 11,
                  strokeWidth: 2.5,
                  maxLines: 1,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'LV $level',
              style: const TextStyle(
                color: AppTheme.panelBorder,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CurrencyIcon(kind: CurrencyIconKind.coin, size: 15),
              const SizedBox(width: 3),
              OutlinedText(
                Fmt.compact(cost),
                fontSize: 13,
                strokeWidth: 2.5,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChevronArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final path = Path()
      ..moveTo(0, cy)
      ..lineTo(22, 0)
      ..lineTo(22, cy - 8)
      ..lineTo(size.width - 22, cy - 8)
      ..lineTo(size.width - 22, 0)
      ..lineTo(size.width, cy)
      ..lineTo(size.width - 22, size.height)
      ..lineTo(size.width - 22, cy + 8)
      ..lineTo(22, cy + 8)
      ..lineTo(22, size.height)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFEA61), Color(0xFFFF9500)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFB54E00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
