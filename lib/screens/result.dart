import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/balance.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../state/game_state.dart';
import '../widgets/chunky_button.dart';
import '../widgets/currency_chip.dart';
import '../widgets/panel.dart';
import '../widgets/progress_road.dart';

/// Result popup matching screenshot 3: trophy + red ribbon, bold gold title,
/// distance/bonus inset cards, counting-up total coins, progress road,
/// oscillating multiplier bar (x2 x3 x5 x3 x2), GET xN ad button, Collect.
class ResultScreen extends StatefulWidget {
  final double distance;
  final int smashed;
  final bool isNewRecord;
  final bool reachedFinish;
  final int seed;

  const ResultScreen({
    super.key,
    required this.distance,
    required this.smashed,
    required this.isNewRecord,
    required this.reachedFinish,
    required this.seed,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryAnim;
  late final AnimationController _arrowAnim;
  late final AnimationController _countAnim;
  late final AnimationController _confettiAnim;
  bool _arrowFrozen = false;
  bool _claiming = false;
  int _frozenIndex = 2;

  @override
  void initState() {
    super.initState();
    _entryAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..forward();

    _arrowAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _countAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    _confettiAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _entryAnim.dispose();
    _arrowAnim.dispose();
    _countAnim.dispose();
    _confettiAnim.dispose();
    super.dispose();
  }

  int get _currentMultIndex {
    if (_arrowFrozen) return _frozenIndex;
    final v = _arrowAnim.value;
    final idx = (v * Balance.resultMultipliers.length).floor();
    return idx.clamp(0, Balance.resultMultipliers.length - 1);
  }

  int get _currentMultiplier => Balance.resultMultipliers[_currentMultIndex];

  Future<void> _onGetMultiplier() async {
    if (_claiming) return;
    final gs = context.read<GameState>();
    gs.audio.playButton();

    final lockedIdx = _currentMultIndex;
    final lockedMult = Balance.resultMultipliers[lockedIdx];
    setState(() {
      _claiming = true;
      _arrowFrozen = true;
      _frozenIndex = lockedIdx;
    });
    _arrowAnim.stop();

    final watched = await gs.rewardedAd.show(context);
    if (!mounted) return;

    if (watched) {
      gs.recordVideoWatched();
      gs.grantRunRewards(
        distance: widget.distance,
        smashed: widget.smashed,
        multiplier: lockedMult,
      );
      Navigator.of(context).pop();
    } else {
      setState(() {
        _claiming = false;
        _arrowFrozen = false;
      });
      _arrowAnim.repeat(reverse: true);
    }
  }

  void _onCollect() {
    if (_claiming) return;
    setState(() => _claiming = true);
    final gs = context.read<GameState>();
    gs.onUiButtonPressed();
    gs.grantRunRewards(
      distance: widget.distance,
      smashed: widget.smashed,
      multiplier: 1,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();
    final baseCoins = Balance.baseCoins(
      distance: widget.distance,
      incomeLvl: gs.incomeLvl,
    );
    final bonusMult = Balance.bonusMultiplier(widget.smashed);
    final bonusCoins = Balance.bonusCoins(base: baseCoins, smashed: widget.smashed);
    final totalCoins = baseCoins + bonusCoins;

    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.48),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Falling confetti behind/around the panel.
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _confettiAnim,
              builder: (_, __) => CustomPaint(
                painter: _ConfettiPainter(_confettiAnim.value),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.35),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: _entryAnim,
                  curve: Curves.easeOutBack,
                )),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.85, end: 1.0).animate(
                    CurvedAnimation(
                      parent: _entryAnim,
                      curve: Curves.easeOutBack,
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 16,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Trophy + ribbon overlapping the top of the panel.
                        Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.topCenter,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 72),
                              child: GamePanel(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  36,
                                  16,
                                  34,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Heavy 3D title.
                                    OutlinedText(
                                      widget.isNewRecord
                                          ? 'NEW\nRECORD!'
                                          : 'NICE\nROLL!',
                                      fontSize: 34,
                                      color: widget.isNewRecord
                                          ? AppTheme.goldTop
                                          : Colors.white,
                                      strokeColor: const Color(0xFF472500),
                                      strokeWidth: 5.5,
                                      shadowOffsetY: 3.5,
                                    ),
                                    const SizedBox(height: 14),

                                    // Distance & Bonus inset cards.
                                    Row(
                                      children: [
                                        Expanded(
                                          child: InsetCard(
                                            child: Column(
                                              children: [
                                                const OutlinedText(
                                                  'DISTANCE',
                                                  fontSize: 12,
                                                  strokeWidth: 2.5,
                                                ),
                                                const SizedBox(height: 6),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    const Icon(
                                                      Icons.add_road_rounded,
                                                      color: Colors.white,
                                                      size: 20,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    OutlinedText(
                                                      '${widget.distance.floor()}m',
                                                      fontSize: 17,
                                                      strokeWidth: 3,
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    const CurrencyIcon(
                                                      kind: CurrencyIconKind.coin,
                                                      size: 16,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    OutlinedText(
                                                      Fmt.grouped(baseCoins),
                                                      fontSize: 14,
                                                      strokeWidth: 2.5,
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: InsetCard(
                                            child: Column(
                                              children: [
                                                const OutlinedText(
                                                  'BONUS',
                                                  fontSize: 12,
                                                  strokeWidth: 2.5,
                                                ),
                                                const SizedBox(height: 6),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    const CurrencyIcon(
                                                      kind: CurrencyIconKind.gear,
                                                      size: 19,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    OutlinedText(
                                                      'X${bonusMult.toStringAsFixed(1)}',
                                                      fontSize: 17,
                                                      strokeWidth: 3,
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    const CurrencyIcon(
                                                      kind: CurrencyIconKind.coin,
                                                      size: 16,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    OutlinedText(
                                                      Fmt.grouped(bonusCoins),
                                                      fontSize: 14,
                                                      strokeWidth: 2.5,
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),

                                    // Counting-up TOTAL coins.
                                    AnimatedBuilder(
                                      animation: _countAnim,
                                      builder: (_, __) {
                                        final shown = (totalCoins *
                                                Curves.easeOut
                                                    .transform(_countAnim.value))
                                            .round();
                                        return Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const OutlinedText(
                                              'TOTAL',
                                              fontSize: 20,
                                              strokeWidth: 3.5,
                                            ),
                                            const SizedBox(width: 8),
                                            const CurrencyIcon(
                                              kind: CurrencyIconKind.coin,
                                              size: 26,
                                            ),
                                            const SizedBox(width: 6),
                                            OutlinedText(
                                              '+ ${Fmt.grouped(shown)}',
                                              fontSize: 24,
                                              color: AppTheme.goldTop,
                                              strokeWidth: 4,
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 10),

                                    // Road progress bar (800, 1600, 2400, 3200, 4000).
                                    ProgressRoad(distance: widget.distance),
                                  ],
                                ),
                              ),
                            ),

                            // Trophy cup + laurel header at very top.
                            const Positioned(
                              top: 0,
                              child: Icon(
                                Icons.emoji_events_rounded,
                                size: 68,
                                color: AppTheme.gold,
                                shadows: [
                                  Shadow(
                                    color: Color(0xFF7D4B00),
                                    offset: Offset(0, 3),
                                    blurRadius: 3,
                                  ),
                                ],
                              ),
                            ),

                            // Red "CONGRATULATIONS!" ribbon banner.
                            Positioned(
                              top: 56,
                              child: RibbonBanner(
                                text: widget.reachedFinish
                                    ? 'FINISH WALL!'
                                    : 'CONGRATULATIONS!',
                                fontSize: 16,
                                horizontalPadding: 22,
                              ),
                            ),

                            // Multiplier bar overlapping bottom edge of the panel.
                            Positioned(
                              bottom: -24,
                              left: 16,
                              right: 16,
                              child: AnimatedBuilder(
                                animation: _arrowAnim,
                                builder: (_, __) {
                                  final idx = _currentMultIndex;
                                  final arrowPos = _arrowFrozen
                                      ? (idx + 0.5) /
                                          Balance.resultMultipliers.length
                                      : _arrowAnim.value;
                                  return _MultiplierBar(
                                    multipliers: Balance.resultMultipliers,
                                    activeIndex: idx,
                                    arrowFraction: arrowPos,
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 46),

                        // GET xN rewarded ad button.
                        AnimatedBuilder(
                          animation: _arrowAnim,
                          builder: (_, __) {
                            final m = _currentMultiplier;
                            return ChunkyButton.primary(
                              width: 220,
                              height: 58,
                              countForInterstitial: false,
                              onPressed: _claiming ? null : _onGetMultiplier,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.play_arrow_rounded,
                                      color: AppTheme.primaryShadow,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  OutlinedText(
                                    'GET X$m',
                                    fontSize: 22,
                                    strokeWidth: 4,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 14),

                        // Normal collect button.
                        GestureDetector(
                          onTap: _onCollect,
                          child: const Text(
                            'Collect',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              decoration: TextDecoration.underline,
                              decorationColor: Colors.white,
                              decorationThickness: 2,
                              shadows: [
                                Shadow(
                                  color: Colors.black54,
                                  offset: Offset(0, 2),
                                  blurRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MultiplierBar extends StatelessWidget {
  final List<int> multipliers;
  final int activeIndex;
  final double arrowFraction;

  const _MultiplierBar({
    required this.multipliers,
    required this.activeIndex,
    required this.arrowFraction,
  });

  Color _tileColor(int mult, bool isCenter) {
    if (isCenter) return const Color(0xFF9C27B0); // purple center x5
    if (mult >= 3) return const Color(0xFFFFCA28); // yellow x3
    return const Color(0xFFFF7043); // orange x2
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppTheme.panelBorder,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.panelBorderShadow, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            offset: const Offset(0, 4),
            blurRadius: 6,
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final arrowX =
              (arrowFraction * constraints.maxWidth).clamp(12.0, constraints.maxWidth - 12.0);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                children: [
                  for (int i = 0; i < multipliers.length; i++)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        height: 36,
                        decoration: BoxDecoration(
                          color: _tileColor(multipliers[i], i == 2),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: i == activeIndex
                                ? Colors.white
                                : Colors.black26,
                            width: i == activeIndex ? 2.5 : 1.2,
                          ),
                        ),
                        child: Center(
                          child: OutlinedText(
                            'x${multipliers[i]}',
                            fontSize: 16,
                            strokeWidth: 3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              // Oscillating glossy red diamond pointer arrow.
              Positioned(
                left: arrowX - 11,
                bottom: -20,
                child: CustomPaint(
                  size: const Size(22, 24),
                  painter: _PointerArrowPainter(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PointerArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height * 0.62)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(0, size.height * 0.62)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFFE53935));
    canvas.drawPath(
      p,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.6),
      2.6,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  static const List<Color> _colors = <Color>[
    Color(0xFFFFC857),
    Color(0xFFFF5252),
    Color(0xFF69F0AE),
    Color(0xFF40C4FF),
    Color(0xFFE040FB),
  ];

  const _ConfettiPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(123);
    for (int i = 0; i < 36; i++) {
      final bx = rng.nextDouble() * size.width;
      final by = (rng.nextDouble() + progress) % 1.0 * size.height;
      final sway = math.sin(progress * math.pi * 2 + i) * 14;
      final rot = progress * math.pi * 4 + i;
      canvas.save();
      canvas.translate(bx + sway, by);
      canvas.rotate(rot);
      canvas.drawRect(
        const Rect.fromLTWH(-5, -3, 10, 6),
        Paint()..color = _colors[i % _colors.length].withValues(alpha: 0.85),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
