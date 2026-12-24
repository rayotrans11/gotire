import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../render/tire_mesh.dart';
import '../models/tire_tier.dart';

/// Branded glossy loading screen matching Go Tire's winter casual-3D style.
class LoadingScreen extends StatefulWidget {
  final double progress;
  final String statusText;

  const LoadingScreen({
    super.key,
    required this.progress,
    required this.statusText,
  });

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _spinAnim;
  late final AnimationController _snowAnim;
  late final AnimationController _pulseAnim;

  @override
  void initState() {
    super.initState();
    _spinAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _snowAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
    _pulseAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _spinAnim.dispose();
    _snowAnim.dispose();
    _pulseAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pct = (widget.progress.clamp(0.0, 1.0) * 100).round();

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Glossy teal-to-sky winter gradient background.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0E6E85),
                  Color(0xFF0B4F63),
                  Color(0xFF073242),
                ],
              ),
            ),
          ),

          // Subtle diagonal glossy sun-ray sheen.
          IgnorePointer(
            child: CustomPaint(painter: _SunburstPainter()),
          ),

          // Gently drifting snow particles.
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _snowAnim,
              builder: (_, __) => CustomPaint(
                painter: _SnowPainter(_snowAnim.value),
              ),
            ),
          ),

          // Center branding + progress bar.
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),

                  // Glowing gold-framed app icon emblem.
                  AnimatedBuilder(
                    animation: _pulseAnim,
                    builder: (_, child) {
                      final scale = 1.0 + _pulseAnim.value * 0.045;
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: Container(
                      width: 148,
                      height: 148,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(34),
                        border: Border.all(
                          color: AppTheme.panelBorder,
                          width: 5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.panelBorder.withValues(alpha: 0.45),
                            blurRadius: 26,
                            spreadRadius: 3,
                          ),
                          const BoxShadow(
                            color: AppTheme.panelBorderShadow,
                            offset: Offset(0, 6),
                            blurRadius: 0,
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.42),
                            offset: const Offset(0, 14),
                            blurRadius: 22,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(29),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: AppTheme.panelInset,
                            padding: const EdgeInsets.all(14),
                            child: CustomPaint(
                              painter: TireBadgePainter(tier: TireTier.of(5)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),

                  const OutlinedText(
                    'GO TIRE',
                    fontSize: 48,
                    color: AppTheme.panelBorder,
                    strokeColor: Color(0xFF4F2800),
                    strokeWidth: 7,
                    shadowOffsetY: 4,
                    letterSpacing: 1.8,
                  ),
                  const SizedBox(height: 6),
                  const OutlinedText(
                    'LAUNCH • SMASH • MERGE',
                    fontSize: 13,
                    color: Colors.white,
                    strokeWidth: 2.8,
                    letterSpacing: 1.6,
                  ),

                  const Spacer(flex: 2),

                  // Small spinning tire loader indicator.
                  AnimatedBuilder(
                    animation: _spinAnim,
                    builder: (_, child) => Transform.rotate(
                      angle: _spinAnim.value * math.pi * 2,
                      child: child,
                    ),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: CustomPaint(
                        painter: TireBadgePainter(tier: TireTier.of(1)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Glossy golden progress bar inside dark pill frame.
                  Container(
                    height: 26,
                    width: double.infinity,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppTheme.panelInset,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.panelBorder,
                        width: 2.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          offset: const Offset(0, 4),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: AnimatedFractionallySizedBox(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                              widthFactor: widget.progress.clamp(0.04, 1.0),
                              heightFactor: 1.0,
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      AppTheme.goldTop,
                                      AppTheme.primary,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        OutlinedText(
                          '$pct%',
                          fontSize: 12,
                          strokeWidth: 2.4,
                          shadowOffsetY: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.statusText,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SunburstPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.36);
    final radius = size.longestSide * 0.9;
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.045);
    const rays = 12;
    for (int i = 0; i < rays; i++) {
      final start = (i / rays) * math.pi * 2;
      final sweep = math.pi / rays;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(
          Rect.fromCircle(center: center, radius: radius),
          start,
          sweep,
          false,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SnowPainter extends CustomPainter {
  final double progress;

  const _SnowPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(42);
    for (int i = 0; i < 30; i++) {
      final bx = rng.nextDouble() * size.width;
      final by = (rng.nextDouble() + progress) % 1.0 * size.height;
      final sway = math.sin(progress * math.pi * 2 + i) * 10;
      final r = 2.0 + rng.nextDouble() * 3.5;
      canvas.drawCircle(
        Offset(bx + sway, by),
        r,
        Paint()..color = Colors.white.withValues(alpha: 0.22 + rng.nextDouble() * 0.28),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
