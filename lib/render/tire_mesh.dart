import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/balance.dart';
import '../engine/camera3d.dart';
import '../models/tire_tier.dart';
import 'mesh.dart';

/// 24-segment 3D rolling tire mesh renderer plus a matching glossy 2D top-down
/// tire painter used on the Merge grid.
class TireRenderer {
  TireRenderer._();

  static const int segments = 24;
  static const List<Color> _sprinkleColors = <Color>[
    Color(0xFFFFEB3B),
    Color(0xFF40C4FF),
    Color(0xFF69F0AE),
    Color(0xFFFFFFFF),
    Color(0xFFFF5252),
  ];

  static void drawTire3D({
    required Canvas canvas,
    required Size size,
    required Camera3D cam,
    required double x,
    required double y,
    required double z,
    required double spinAngle,
    required double leanAngle,
    required double wobbleAngle,
    required TireTier tier,
  }) {
    final r = Balance.tireRadius;
    final hw = Balance.tireHalfWidth;
    final totalLean = leanAngle + wobbleAngle;
    final cosL = math.cos(totalLean);
    final sinL = math.sin(totalLean);

    Vec3 localToWorld(double lx, double ly, double lz) {
      // Spin around X axis (rolling forward).
      final cosS = math.cos(spinAngle);
      final sinS = math.sin(spinAngle);
      final sy = ly * cosS - lz * sinS;
      final sz = ly * sinS + lz * cosS;
      // Lean around Z axis (steering & wobble fall).
      final rx = lx * cosL - sy * sinL;
      final ry = lx * sinL + sy * cosL;
      return Vec3(x + rx, y + ry, z + sz);
    }

    // Soft white/glow halo outline behind the tire (matches screenshot style).
    final centerProj = project(Vec3(x, y, z), cam, size);
    final edgeTop = project(Vec3(x, y + r, z), cam, size);
    final edgeSide = project(Vec3(x + hw, y, z), cam, size);
    if (centerProj != null && edgeTop != null && edgeSide != null) {
      final prH = (centerProj.dy - edgeTop.dy).abs();
      final prW = (edgeSide.dx - centerProj.dx).abs() + prH * 0.14;
      canvas.save();
      canvas.translate(centerProj.dx, centerProj.dy);
      canvas.rotate(totalLean);
      final glowPaint = Paint()
        ..color = tier.hasGlow
            ? tier.rimColor.withValues(alpha: 0.72)
            : Colors.white.withValues(alpha: 0.92)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: prW * 2.28,
            height: prH * 2.12,
          ),
          Radius.circular(prW * 1.15),
        ),
        glowPaint,
      );
      canvas.restore();
    }

    final distZ = z - cam.z;
    final treadFaces = <_DepthFace>[];

    // 24 tread quads around the circumference.
    for (int i = 0; i < segments; i++) {
      final a0 = (i / segments) * math.pi * 2.0;
      final a1 = ((i + 1) / segments) * math.pi * 2.0;
      final y0 = math.cos(a0) * r;
      final z0 = math.sin(a0) * r;
      final y1 = math.cos(a1) * r;
      final z1 = math.sin(a1) * r;

      final v0 = localToWorld(-hw, y0, z0);
      final v1 = localToWorld(-hw, y1, z1);
      final v2 = localToWorld(hw, y1, z1);
      final v3 = localToWorld(hw, y0, z0);

      final isStripe = i.isEven;
      final base = tier.hasDeepTread
          ? (isStripe ? tier.treadHighlight : tier.treadColor)
          : (isStripe ? tier.treadColor : tier.treadHighlight);

      // Center depth for painter's sort.
      final avgZ = (v0.z + v1.z + v2.z + v3.z) * 0.25;
      treadFaces.add(_DepthFace(
        avgZ: avgZ,
        face: Face3D(
          verts: [v0, v1, v2, v3],
          color: base,
          cullBack: true,
          emissive: tier.isGold || tier.hasGlow,
        ),
      ));

      // On the right side (frosting side for Donut!), add a glossy sidewall strip.
      final sideColor = tier.sidewallColor;
      final midR = r * 0.86;
      final s0 = localToWorld(hw, y0, z0);
      final s1 = localToWorld(hw, y1, z1);
      final s2 = localToWorld(hw + 0.015, math.cos(a1) * midR, math.sin(a1) * midR);
      final s3 = localToWorld(hw + 0.015, math.cos(a0) * midR, math.sin(a0) * midR);
      treadFaces.add(_DepthFace(
        avgZ: (s0.z + s1.z + s2.z + s3.z) * 0.25 - 0.01,
        face: Face3D(
          verts: [s0, s1, s2, s3],
          color: sideColor,
          cullBack: false,
          emissive: tier.hasSprinkles || tier.hasGlow,
        ),
      ));

      // Left sidewall strip.
      final l0 = localToWorld(-hw, y0, z0);
      final l1 = localToWorld(-hw, y1, z1);
      final l2 = localToWorld(-hw - 0.01, math.cos(a1) * midR, math.sin(a1) * midR);
      final l3 = localToWorld(-hw - 0.01, math.cos(a0) * midR, math.sin(a0) * midR);
      treadFaces.add(_DepthFace(
        avgZ: (l0.z + l1.z + l2.z + l3.z) * 0.25 - 0.01,
        face: Face3D(
          verts: [l0, l1, l2, l3],
          color: sideColor,
          cullBack: false,
          emissive: tier.hasGlow,
        ),
      ));
    }

    treadFaces.sort((a, b) => b.avgZ.compareTo(a.avgZ));
    for (final df in treadFaces) {
      RenderUtil.drawFace(canvas, size, cam, df.face, distZOverride: distZ);
    }

    // Draw side rim & tier-specific face details on the more visible side face.
    final visibleSideX = (cam.effX >= x) ? hw + 0.02 : -hw - 0.02;
    final sidePts = <Offset>[];
    for (int i = 0; i < segments; i++) {
      final a = (i / segments) * math.pi * 2.0;
      final wp = localToWorld(
        visibleSideX,
        math.cos(a) * r * 0.96,
        math.sin(a) * r * 0.96,
      );
      final sp = project(wp, cam, size);
      if (sp != null) sidePts.add(sp);
    }

    if (sidePts.length >= 6) {
      final path = Path()..addPolygon(sidePts, true);
      final rimPaint = Paint()
        ..color = tier.sidewallColor
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, rimPaint);

      // Draw donut frosting waves & sprinkles right on the 3D tire side!
      if (tier.hasSprinkles) {
        final frostingPaint = Paint()
          ..color = const Color(0xFFFF69B4)
          ..style = PaintingStyle.fill;
        canvas.drawPath(path, frostingPaint);
        for (int i = 0; i < 14; i++) {
          final a = (i / 14.0) * math.pi * 2.0 + 0.2;
          final sr = r * (0.48 + (i % 3) * 0.14);
          final sp = project(
            localToWorld(visibleSideX * 1.04, math.cos(a) * sr, math.sin(a) * sr),
            cam,
            size,
          );
          if (sp != null) {
            final p = Paint()
              ..color = _sprinkleColors[i % _sprinkleColors.length]
              ..strokeWidth = 2.6
              ..strokeCap = StrokeCap.round;
            canvas.drawLine(
              sp + Offset(math.cos(a) * 2.5, math.sin(a) * 2.5),
              sp - Offset(math.cos(a) * 2.5, math.sin(a) * 2.5),
              p,
            );
          }
        }
      } else {
        // Inner rim circle.
        final innerPts = <Offset>[];
        for (int i = 0; i < segments; i++) {
          final a = (i / segments) * math.pi * 2.0;
          final wp = localToWorld(
            visibleSideX * 1.02,
            math.cos(a) * r * 0.56,
            math.sin(a) * r * 0.56,
          );
          final sp = project(wp, cam, size);
          if (sp != null) innerPts.add(sp);
        }
        if (innerPts.length >= 6) {
          canvas.drawPath(
            Path()..addPolygon(innerPts, true),
            Paint()..color = tier.rimColor,
          );
        }
      }
    }
  }
}

class _DepthFace {
  final double avgZ;
  final Face3D face;

  const _DepthFace({required this.avgZ, required this.face});
}

/// Crisp, glossy 2D top-down tire icon matching the Merge screenshot style.
class TireBadgePainter extends CustomPainter {
  final TireTier tier;

  const TireBadgePainter({required this.tier});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) * 0.44;

    // Drop shadow.
    canvas.drawCircle(
      c + Offset(0, r * 0.1),
      r * 1.02,
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );

    // Outer glow for neon/gold.
    if (tier.hasGlow) {
      canvas.drawCircle(
        c,
        r * 1.08,
        Paint()
          ..color = tier.rimColor.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }

    if (tier.hasSprinkles) {
      // Donut dough outer rim.
      canvas.drawCircle(c, r, Paint()..color = tier.treadColor);
      // Pink glossy frosting.
      final frostingPath = Path();
      const lobes = 12;
      for (int i = 0; i < lobes * 4; i++) {
        final a = (i / (lobes * 4)) * math.pi * 2;
        final wave = math.sin(a * lobes) * 0.04;
        final rr = r * (0.93 + wave);
        final pt = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
        if (i == 0) {
          frostingPath.moveTo(pt.dx, pt.dy);
        } else {
          frostingPath.lineTo(pt.dx, pt.dy);
        }
      }
      frostingPath.close();
      canvas.drawPath(
        frostingPath,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.35),
            radius: 1.0,
            colors: [
              const Color(0xFFFF9BD2),
              tier.sidewallColor,
              const Color(0xFFD93682),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
      // Sprinkles!
      final rng = math.Random(55);
      for (int i = 0; i < 24; i++) {
        final a = rng.nextDouble() * math.pi * 2;
        final dist = r * (0.48 + rng.nextDouble() * 0.34);
        final sc = c + Offset(math.cos(a) * dist, math.sin(a) * dist);
        final sa = rng.nextDouble() * math.pi;
        final p = Paint()
          ..color = TireRenderer._sprinkleColors[i % TireRenderer._sprinkleColors.length]
          ..strokeWidth = r * 0.065
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          sc + Offset(math.cos(sa) * r * 0.09, math.sin(sa) * r * 0.09),
          sc - Offset(math.cos(sa) * r * 0.09, math.sin(sa) * r * 0.09),
          p,
        );
      }
      // Glossy top-left shine.
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.72),
        math.pi * 1.05,
        math.pi * 0.55,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.08
          ..strokeCap = StrokeCap.round,
      );
      // Donut hole.
      canvas.drawCircle(c, r * 0.32, Paint()..color = const Color(0xFF0A3949));
      canvas.drawCircle(
        c,
        r * 0.32,
        Paint()
          ..color = tier.treadColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.06,
      );
      return;
    }

    // Outer tire body.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [tier.treadHighlight, tier.treadColor],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // Tread notches around edge.
    final notchCount = tier.hasDeepTread ? 16 : 24;
    final notchPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.42)
      ..strokeWidth = tier.hasDeepTread ? r * 0.14 : r * 0.06
      ..strokeCap = StrokeCap.butt;
    for (int i = 0; i < notchCount; i++) {
      final a = (i / notchCount) * math.pi * 2;
      canvas.drawLine(
        c + Offset(math.cos(a) * r * 0.80, math.sin(a) * r * 0.80),
        c + Offset(math.cos(a) * r * 1.0, math.sin(a) * r * 1.0),
        notchPaint,
      );
    }

    // Sidewall ring.
    canvas.drawCircle(
      c,
      r * 0.78,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.35),
          colors: [
            Color.lerp(tier.sidewallColor, Colors.white, 0.22)!,
            tier.sidewallColor,
            Color.lerp(tier.sidewallColor, Colors.black, 0.25)!,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.78)),
    );

    // Inner rim circle.
    final rimR = tier.hasRivets && !tier.hasDeepTread ? r * 0.68 : r * 0.52;
    canvas.drawCircle(
      c,
      rimR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [
            Color.lerp(tier.rimColor, Colors.white, 0.3)!,
            tier.rimColor,
            Color.lerp(tier.rimColor, Colors.black, 0.2)!,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: rimR)),
    );

    if (tier.hasWoodSpokes) {
      final spokePaint = Paint()
        ..color = tier.treadColor
        ..strokeWidth = r * 0.11
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 6; i++) {
        final a = (i / 6) * math.pi * 2;
        canvas.drawLine(
          c,
          c + Offset(math.cos(a) * rimR * 0.92, math.sin(a) * rimR * 0.92),
          spokePaint,
        );
      }
    }

    if (tier.hasCheeseHoles) {
      final holePaint = Paint()..color = tier.hubColor.withValues(alpha: 0.75);
      final positions = <Offset>[
        Offset(0.36, -0.18),
        Offset(-0.38, 0.20),
        Offset(0.10, 0.42),
        Offset(-0.22, -0.38),
      ];
      for (final p in positions) {
        canvas.drawCircle(
          c + Offset(p.dx * r, p.dy * r),
          r * 0.11,
          holePaint,
        );
      }
    }

    if (tier.hasRivets) {
      final rivetCount = 12;
      for (int i = 0; i < rivetCount; i++) {
        final a = (i / rivetCount) * math.pi * 2;
        final rp = c + Offset(math.cos(a) * r * 0.62, math.sin(a) * r * 0.62);
        canvas.drawCircle(rp, r * 0.045, Paint()..color = tier.accentColor);
      }
    }

    // Center hub + lug nuts.
    canvas.drawCircle(c, r * 0.22, Paint()..color = tier.hubColor);
    canvas.drawCircle(
      c,
      r * 0.22,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.04,
    );
    for (int i = 0; i < 4; i++) {
      final a = (i / 4) * math.pi * 2 + math.pi / 4;
      canvas.drawCircle(
        c + Offset(math.cos(a) * r * 0.32, math.sin(a) * r * 0.32),
        r * 0.055,
        Paint()..color = tier.accentColor,
      );
    }

    // Crisp rim outline & top shine.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.84),
      math.pi * 1.1,
      math.pi * 0.45,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.07
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant TireBadgePainter oldDelegate) =>
      oldDelegate.tier.tier != tier.tier;
}
