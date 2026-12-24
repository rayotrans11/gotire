import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

import '../core/balance.dart';
import '../core/theme.dart';
import '../engine/physics.dart';
import '../render/world_painter.dart';
import '../state/game_state.dart';
import '../widgets/chunky_button.dart';
import '../widgets/panel.dart';
import 'result.dart';

class PlayScreen extends StatefulWidget {
  final int seed;

  const PlayScreen({super.key, required this.seed});

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen>
    with TickerProviderStateMixin {
  late final Ticker _ticker;
  late final TirePhysics _physics;
  late final AnimationController _hintAnim;

  Duration? _lastElapsed;
  bool _paused = false;
  bool _resultShown = false;
  Offset? _dragStart;
  bool _showCancelledToast = false;
  double _initialBest = 0.0;
  double _maxSpeedRef = 45.0;

  @override
  void initState() {
    super.initState();
    final gs = context.read<GameState>();
    _initialBest = gs.bestDistance;
    _maxSpeedRef = Balance.launchSpeed(
      powerLvl: gs.powerLvl,
      tier: gs.highestTier,
      charge: 1.0,
    );
    _physics = TirePhysics(seed: widget.seed);
    _physics.resetForRun(
      seed: widget.seed,
      tier: gs.highestTier,
      powerLvl: gs.powerLvl,
      gripLvl: gs.gripLvl,
    );

    _hintAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);

    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    if (_paused || _resultShown) {
      _lastElapsed = elapsed;
      return;
    }
    final last = _lastElapsed;
    _lastElapsed = elapsed;
    if (last == null) return;

    final rawDt = (elapsed - last).inMicroseconds / 1e6;
    final events = _physics.updateFrame(rawDt);
    final gs = context.read<GameState>();

    for (final evt in events) {
      switch (evt.kind) {
        case ImpactEventKind.smallHit:
          gs.audio.playSmallHit();
        case ImpactEventKind.bigHit:
          gs.audio.playBigHit();
        case ImpactEventKind.boost:
          gs.audio.playCoin();
        case ImpactEventKind.edgeBump:
          gs.audio.hapticLight();
        case ImpactEventKind.finishWall:
          gs.audio.playRecord();
        case ImpactEventKind.none:
          break;
      }
    }

    if (_physics.phase == RunPhase.done && !_resultShown) {
      _resultShown = true;
      gs.audio.stopRollLoop();
      final isRecord = _physics.z > _initialBest;
      if (isRecord) gs.audio.playRecord();
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          opaque: false,
          transitionDuration: const Duration(milliseconds: 280),
          pageBuilder: (_, __, ___) => ResultScreen(
            distance: _physics.z,
            smashed: _physics.smashedCount,
            isNewRecord: isRecord,
            reachedFinish: _physics.reachedFinish,
            seed: widget.seed,
          ),
        ),
      );
      return;
    }

    if (mounted) setState(() {});
  }

  void _onPanStart(DragStartDetails d) {
    if (_paused) return;
    if (_physics.phase == RunPhase.idle || _physics.phase == RunPhase.aiming) {
      _dragStart = d.localPosition;
      _showCancelledToast = false;
      _physics.startAiming();
    } else if (_physics.phase == RunPhase.rolling) {
      _updateSteer(d.localPosition.dx);
    }
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (_paused) return;
    if (_physics.phase == RunPhase.aiming && _dragStart != null) {
      final delta = d.localPosition - _dragStart!;
      final screenW = MediaQuery.sizeOf(context).width;
      final angle = ((delta.dx / (screenW * 0.42)) * Balance.maxAimAngleRad)
          .clamp(-Balance.maxAimAngleRad, Balance.maxAimAngleRad);
      final pull = (delta.dy / 130.0).clamp(0.0, 1.0);
      _physics.updateAim(angleRad: angle, pullCharge: pull);
    } else if (_physics.phase == RunPhase.rolling) {
      _updateSteer(d.localPosition.dx);
    }
  }

  void _onPanEnd(DragEndDetails _) {
    if (_paused) return;
    if (_physics.phase == RunPhase.aiming) {
      final gs = context.read<GameState>();
      final launched = _physics.launch();
      if (launched) {
        gs.audio.playLaunch();
        gs.audio.startRollLoop();
      } else {
        setState(() => _showCancelledToast = true);
      }
      _dragStart = null;
    } else if (_physics.phase == RunPhase.rolling) {
      _physics.clearSteerTarget();
    }
  }

  void _updateSteer(double localX) {
    final w = MediaQuery.sizeOf(context).width;
    final norm = ((localX / w) * 2.0 - 1.0).clamp(-1.0, 1.0);
    _physics.setSteerTarget(norm * Balance.tireMaxX);
  }

  void _togglePause() {
    final gs = context.read<GameState>();
    gs.audio.playButton();
    setState(() => _paused = !_paused);
    if (_paused) {
      gs.audio.stopRollLoop();
    } else if (_physics.phase == RunPhase.rolling) {
      gs.audio.startRollLoop();
    }
  }

  @override
  void dispose() {
    context.read<GameState>().audio.stopRollLoop();
    _ticker.dispose();
    _hintAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GameState>();
    final isAimingPhase =
        _physics.phase == RunPhase.idle || _physics.phase == RunPhase.aiming;
    final speedFrac = (_physics.speed / math.max(1.0, _maxSpeedRef)).clamp(0.0, 1.0);

    return Scaffold(
      body: GestureDetector(
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Full-screen 3D world canvas.
            CustomPaint(
              painter: WorldPainter(
                physics: _physics,
                tireTier: gs.equippedTire,
                showSlingshot: true,
              ),
              size: Size.infinite,
            ),

            // Aiming guidance UI & power gauge.
            if (isAimingPhase) ...[
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: ChunkyButton.gold(
                      width: 44,
                      height: 44,
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        gs.audio.playButton();
                        Navigator.of(context).pop();
                      },
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const OutlinedText(
                      'DRAG TO AIM, PULL TO POWER',
                      fontSize: 18,
                      color: Color(0xFFFFC83D),
                      strokeColor: Color(0xFF3E2200),
                      strokeWidth: 4,
                    ),
                    const SizedBox(height: 8),
                    if (_physics.phase == RunPhase.aiming)
                      Container(
                        width: 190,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppTheme.chipBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _physics.charge >= Balance.minLaunchCharge
                                ? AppTheme.panelBorder
                                : Colors.white38,
                            width: 2,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: FractionallySizedBox(
                            widthFactor: _physics.charge,
                            alignment: Alignment.centerLeft,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFF63E089),
                                    Color(0xFFFFC857),
                                    Color(0xFFFF5252),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      AnimatedBuilder(
                        animation: _hintAnim,
                        builder: (_, __) {
                          final dy = _hintAnim.value * 26;
                          return SizedBox(
                            width: 160,
                            height: 62,
                            child: Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                Positioned(
                                  top: dy,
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
                    if (_showCancelledToast) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'PULL FURTHER DOWN TO LAUNCH!',
                          style: TextStyle(
                            color: AppTheme.panelBorder,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],

            // Rolling HUD: top-left distance pill + speed bar, top-right pause button.
            if (!isAimingPhase)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Dark rounded distance pill matching screenshot 2.
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'DISTANCE',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.6,
                                        height: 1.0,
                                      ),
                                    ),
                                    Text(
                                      '${_physics.z.floor()}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                        height: 1.05,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 10),
                                CustomPaint(
                                  size: const Size(30, 32),
                                  painter: _RoadIconPainter(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            // Speed bar.
                            Container(
                              width: 128,
                              height: 8,
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: FractionallySizedBox(
                                widthFactor: speedFrac,
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF4DF29E),
                                        Color(0xFFFFD83B),
                                        Color(0xFFFF5252),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Pause button.
                      ChunkyButton.gold(
                        width: 46,
                        height: 46,
                        padding: EdgeInsets.zero,
                        onPressed: _togglePause,
                        child: const Icon(
                          Icons.pause_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Pause modal overlay.
            if (_paused)
              ColoredBox(
                color: Colors.black.withValues(alpha: 0.55),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 42),
                    child: GamePanel(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const OutlinedText('PAUSED', fontSize: 28),
                          const SizedBox(height: 18),
                          ChunkyButton.positive(
                            width: double.infinity,
                            onPressed: _togglePause,
                            child: const OutlinedText('RESUME', fontSize: 18),
                          ),
                          const SizedBox(height: 12),
                          ChunkyButton.primary(
                            width: double.infinity,
                            onPressed: () {
                              gs.audio.playButton();
                              gs.audio.stopRollLoop();
                              Navigator.of(context).pop();
                            },
                            child: const OutlinedText('QUIT', fontSize: 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoadIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(size.width * 0.25, 0)
      ..lineTo(size.width * 0.75, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = Colors.white);
    final dash = Paint()
      ..color = Colors.black87
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.14),
      Offset(size.width * 0.5, size.height * 0.34),
      dash,
    );
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.48),
      Offset(size.width * 0.5, size.height * 0.68),
      dash,
    );
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.80),
      Offset(size.width * 0.5, size.height * 0.92),
      dash,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
