import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/balance.dart';
import '../core/theme.dart';
import '../engine/camera3d.dart';
import '../engine/particles.dart';
import '../engine/physics.dart';
import '../engine/track_generator.dart';
import '../models/obstacle.dart';
import '../models/tire_tier.dart';
import 'mesh.dart';
import 'obstacle_meshes.dart';
import 'scenery.dart';
import 'tire_mesh.dart';

class _RenderItem {
  final double sortZ;
  final void Function(Canvas, Size, Camera3D) draw;

  const _RenderItem(this.sortZ, this.draw);
}

/// Complete custom 3D perspective world renderer on Flutter Canvas.
class WorldPainter extends CustomPainter {
  final TirePhysics physics;
  final TireTier tireTier;
  final bool showSlingshot;

  WorldPainter({
    required this.physics,
    required this.tireTier,
    this.showSlingshot = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cam = physics.camera;
    final horizonY = size.height * Balance.horizonRatio;

    // 1. Sky gradient (#9ED8F0 to #FFF1D6).
    final skyRect = Rect.fromLTWH(0, 0, size.width, horizonY + 24);
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.skyTop, AppTheme.skyBottom],
        ).createShader(skyRect),
    );

    // 2. Mountains & right cliff backdrop.
    SceneryRenderer.drawBackdropMountains(canvas, size, cam);

    // 3. Snowy ground plane.
    final groundRect = Rect.fromLTWH(
      0,
      horizonY,
      size.width,
      size.height - horizonY + 4,
    );
    canvas.drawRect(
      groundRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.fog, AppTheme.snow, Color(0xFFDCE6EE)],
          stops: [0.0, 0.25, 1.0],
        ).createShader(groundRect),
    );

    // 4. Asphalt road with yellow edge lines & dashed center line.
    _drawRoad(canvas, size, cam);

    // 5. Speed trail ribbon behind the rolling tire.
    if (physics.phase == RunPhase.rolling && physics.trailPoints.length >= 2) {
      _drawSpeedTrail(canvas, size, cam);
    }

    // 6. Gather all visible objects sorted far to near.
    final items = <_RenderItem>[];

    // Finish wall at 4000 m (always show silhouette faintly when far).
    if (cam.z + 240 >= Balance.maxDistance) {
      items.add(_RenderItem(
        Balance.maxDistance,
        (c, s, k) => SceneryRenderer.drawFinishWall(c, s, k),
      ));
    } else {
      // Distant teaser silhouette of the bullseye wall (matches screenshots!).
      _drawDistantWallSilhouette(canvas, size, cam);
    }

    // Scenery items inside visible frustum.
    for (final TrackSceneryItem item in physics.track.scenery) {
      final dz = item.z - cam.z;
      if (dz < Balance.nearPlane || dz > Balance.fogEnd) continue;
      items.add(_RenderItem(
        item.z,
        (c, s, k) => SceneryRenderer.drawItem(c, s, k, item),
      ));
    }

    // Red distance signs every 100 m.
    final firstSign =
        ((math.max(100.0, cam.z) / Balance.signInterval).ceil() *
                Balance.signInterval)
            .toInt();
    for (int m = firstSign; m <= Balance.maxDistance.toInt(); m += 100) {
      if (m - cam.z > Balance.fogEnd) break;
      final meters = m;
      items.add(_RenderItem(
        meters.toDouble(),
        (c, s, k) => SceneryRenderer.drawDistanceSign(c, s, k, meters),
      ));
    }

    // Obstacles.
    for (final Obstacle obs in physics.track.obstacles) {
      final dz = obs.z - cam.z;
      if (dz < Balance.nearPlane || dz > Balance.fogEnd) continue;
      if (obs.hit && !obs.type.isBoost && obs.hitTime >= Balance.debrisLifetime) {
        continue;
      }
      // Boost pads lie flat on road -> draw before everything else near them.
      if (obs.type.isBoost) {
        items.add(_RenderItem(
          obs.z + 1000.0,
          (c, s, k) => ObstacleRenderer.drawObstacle(c, s, k, obs),
        ));
      } else {
        items.add(_RenderItem(
          obs.z,
          (c, s, k) => ObstacleRenderer.drawObstacle(c, s, k, obs),
        ));
      }
    }

    // Debris particles.
    for (final DebrisParticle p in physics.particles.particles) {
      final dz = p.z - cam.z;
      if (dz < Balance.nearPlane || dz > Balance.fogEnd) continue;
      items.add(_RenderItem(
        p.z,
        (c, s, k) => _drawParticle(c, s, k, p),
      ));
    }

    // Tire shadow + tire itself.
    items.add(_RenderItem(
      physics.z,
      (c, s, k) {
        RenderUtil.drawOvalShadow(
          c,
          s,
          k,
          x: physics.x,
          z: physics.z,
          radiusX: Balance.tireHalfWidth * 1.4,
          radiusZ: Balance.tireRadius * 0.85,
          opacity: 0.34,
        );
        TireRenderer.drawTire3D(
          canvas: c,
          size: s,
          cam: k,
          x: physics.x,
          y: physics.y,
          z: physics.z,
          spinAngle: physics.spinAngle,
          leanAngle: physics.leanAngle,
          wobbleAngle: physics.wobbleAngle,
          tier: tireTier,
        );
      },
    ));

    // Sort strictly far to near.
    items.sort((a, b) => b.sortZ.compareTo(a.sortZ));
    for (final item in items) {
      item.draw(canvas, size, cam);
    }

    // 7. Giant steel slingshot in foreground while idle/aiming or just launched.
    if (showSlingshot && physics.z < 12.0) {
      _drawSlingshot(canvas, size, cam);
    }

    // 8. Floating popups (+2 gear, BOOST!).
    for (final pop in physics.particles.popups) {
      _drawPopup(canvas, size, cam, pop);
    }

    // 9. Speed lines when boosting.
    if (physics.boostTimer > 0) {
      _drawSpeedLines(canvas, size, (physics.boostTimer / 0.9).clamp(0.0, 1.0));
    }
  }

  void _drawRoad(Canvas canvas, Size size, Camera3D cam) {
    final startZ = math.max(-6.0, cam.z + Balance.nearPlane);
    final endZ = math.min(Balance.maxDistance + 4.0, cam.z + Balance.fogEnd);
    final hw = Balance.roadHalfWidth;

    final pNearL = project(Vec3(-hw, 0.0, startZ), cam, size);
    final pNearR = project(Vec3(hw, 0.0, startZ), cam, size);
    final pFarR = project(Vec3(hw, 0.0, endZ), cam, size);
    final pFarL = project(Vec3(-hw, 0.0, endZ), cam, size);
    if (pNearL == null || pNearR == null || pFarR == null || pFarL == null) {
      return;
    }

    // Main asphalt road polygon.
    final roadPath = Path()..addPolygon([pNearL, pNearR, pFarR, pFarL], true);
    canvas.drawPath(
      roadPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.fog, AppTheme.road, AppTheme.roadDark],
          stops: [0.0, 0.25, 1.0],
        ).createShader(Rect.fromPoints(pFarL, pNearR)),
    );

    // Subtle snow shoulder banks.
    final shoulderPaint = Paint()..color = const Color(0xFFD5E0E8);
    final sl0 = project(Vec3(-hw - 0.8, 0.01, startZ), cam, size);
    final sf0 = project(Vec3(-hw - 0.8, 0.01, endZ), cam, size);
    if (sl0 != null && sf0 != null) {
      canvas.drawPath(
        Path()..addPolygon([sl0, pNearL, pFarL, sf0], true),
        shoulderPaint,
      );
    }
    final sr0 = project(Vec3(hw + 0.8, 0.01, startZ), cam, size);
    final srf = project(Vec3(hw + 0.8, 0.01, endZ), cam, size);
    if (sr0 != null && srf != null) {
      canvas.drawPath(
        Path()..addPolygon([pNearR, sr0, srf, pFarR], true),
        shoulderPaint,
      );
    }

    // Yellow solid edge lines.
    final edgeLinePaint = Paint()
      ..color = AppTheme.roadLine.withValues(alpha: 0.9)
      ..strokeWidth = 2.6;
    final eL0 = project(Vec3(-hw + 0.22, 0.01, startZ), cam, size);
    final eL1 = project(Vec3(-hw + 0.22, 0.01, endZ), cam, size);
    final eR0 = project(Vec3(hw - 0.22, 0.01, startZ), cam, size);
    final eR1 = project(Vec3(hw - 0.22, 0.01, endZ), cam, size);
    if (eL0 != null && eL1 != null) canvas.drawLine(eL0, eL1, edgeLinePaint);
    if (eR0 != null && eR1 != null) canvas.drawLine(eR0, eR1, edgeLinePaint);

    // Dashed yellow center line.
    const dashLen = 2.4;
    const gapLen = 2.8;
    const period = dashLen + gapLen;
    final firstDash = (startZ / period).floor() * period;
    final dashPaint = Paint()
      ..color = AppTheme.roadLine
      ..strokeCap = StrokeCap.round;

    for (double dz = firstDash; dz < endZ; dz += period) {
      final a = math.max(startZ, dz);
      final b = math.min(endZ, dz + dashLen);
      if (b <= a) continue;
      final pa = project(Vec3(0.0, 0.01, a), cam, size);
      final pb = project(Vec3(0.0, 0.01, b), cam, size);
      if (pa == null || pb == null) continue;
      final dist = a - cam.z;
      dashPaint.color = applyFog(AppTheme.roadLine, dist);
      dashPaint.strokeWidth = (3.8 * (24.0 / math.max(8.0, dist))).clamp(1.0, 6.0);
      canvas.drawLine(pa, pb, dashPaint);
    }
  }

  void _drawDistantWallSilhouette(Canvas canvas, Size size, Camera3D cam) {
    final horizonY = size.height * Balance.horizonRatio;
    final cx = size.width / 2 - cam.effX * 4.5;
    final w = size.width * 0.16;
    final h = w * 1.15;
    final wallRect = Rect.fromLTWH(cx - w / 2, horizonY - h * 0.92, w, h);
    canvas.drawRect(wallRect, Paint()..color = const Color(0xFFD2CEC8));

    final tc = Offset(cx, wallRect.bottom - h * 0.24);
    final r = w * 0.22;
    canvas.drawCircle(tc, r, Paint()..color = const Color(0xFFD93829));
    canvas.drawCircle(tc, r * 0.65, Paint()..color = Colors.white);
    canvas.drawCircle(tc, r * 0.34, Paint()..color = const Color(0xFFD93829));
  }

  void _drawSpeedTrail(Canvas canvas, Size size, Camera3D cam) {
    final pts = physics.trailPoints;
    final path = Path();
    bool started = false;
    for (final wp in pts) {
      final sp = project(wp, cam, size);
      if (sp == null) continue;
      if (!started) {
        path.moveTo(sp.dx, sp.dy);
        started = true;
      } else {
        path.lineTo(sp.dx, sp.dy);
      }
    }
    if (!started) return;
    canvas.drawPath(
      path,
      Paint()
        ..color = physics.boostTimer > 0
            ? const Color(0xCC39FFCA)
            : const Color(0xAA4DF29E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawSlingshot(Canvas canvas, Size size, Camera3D cam) {
    // Green sloped launch ramp deck right underneath the tire (screenshot 1).
    final deckNearL = project(const Vec3(-1.35, 0.02, -3.2), cam, size);
    final deckNearR = project(const Vec3(1.35, 0.02, -3.2), cam, size);
    final deckFarR = project(const Vec3(1.15, 0.02, 1.3), cam, size);
    final deckFarL = project(const Vec3(-1.15, 0.02, 1.3), cam, size);
    if (deckNearL != null &&
        deckNearR != null &&
        deckFarR != null &&
        deckFarL != null) {
      final deckPath = Path()
        ..addPolygon([deckNearL, deckNearR, deckFarR, deckFarL], true);
      canvas.drawPath(
        deckPath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4CA95F), Color(0xFF74C27F)],
          ).createShader(Rect.fromPoints(deckFarL, deckNearR)),
      );
    }

    // Two wood-orange anchor blocks flanking the ramp.
    for (final side in [-1.0, 1.0]) {
      final blockFaces = RenderUtil.boxFaces(
        cx: side * 1.65,
        cy: 0.7,
        cz: -0.2,
        hx: 0.36,
        hy: 0.72,
        hz: 0.72,
        color: const Color(0xFFD59B56),
        topColor: const Color(0xFFE7B673),
        sideColor: const Color(0xFFA9743A),
      );
      for (final f in blockFaces) {
        RenderUtil.drawFace(canvas, size, cam, f, distZOverride: 4.0);
      }
    }

    // Steel angled slingshot arms rising outward to top left and top right.
    final leftBase = project(const Vec3(-1.55, 0.9, -0.3), cam, size);
    final rightBase = project(const Vec3(1.55, 0.9, -0.3), cam, size);
    final leftTip = Offset(-size.width * 0.04, size.height * 0.44);
    final rightTip = Offset(size.width * 1.04, size.height * 0.44);

    if (leftBase != null && rightBase != null) {
      void drawArm(Offset base, Offset tip, double dir) {
        final wTop = size.width * 0.055;
        final wBot = size.width * 0.095;
        final armPath = Path()
          ..moveTo(base.dx - dir * wBot * 0.4, base.dy + 20)
          ..lineTo(tip.dx - dir * wTop * 0.3, tip.dy)
          ..lineTo(tip.dx + dir * wTop * 1.2, tip.dy + 18)
          ..lineTo(base.dx + dir * wBot * 0.7, base.dy + 34)
          ..close();
        canvas.drawPath(
          armPath,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFFB3C7CC), Color(0xFF7B949C)],
            ).createShader(Rect.fromPoints(base, tip)),
        );
        canvas.drawPath(
          armPath,
          Paint()
            ..color = const Color(0xFF43565C)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }

      drawArm(leftBase, leftTip, 1.0);
      drawArm(rightBase, rightTip, -1.0);

      // Stretching rubber band wrapping behind the tire.
      final bandAnchorL = Offset(size.width * 0.08, size.height * 0.56);
      final bandAnchorR = Offset(size.width * 0.92, size.height * 0.56);
      final tireBack = project(
        Vec3(physics.x, Balance.tireRadius * 0.65, physics.z - Balance.tireRadius * 0.85),
        cam,
        size,
      );
      final pouch = tireBack ?? Offset(size.width / 2, size.height * 0.84);

      final bandShadow = Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final bandPaint = Paint()
        ..color = const Color(0xFF766F62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final bandHighlight = Paint()
        ..color = const Color(0xFFA8A092)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;

      final bp = Path()
        ..moveTo(bandAnchorL.dx, bandAnchorL.dy)
        ..lineTo(pouch.dx, pouch.dy + 6)
        ..lineTo(bandAnchorR.dx, bandAnchorR.dy);
      canvas.drawPath(bp.shift(const Offset(0, 3)), bandShadow);
      canvas.drawPath(bp, bandPaint);
      canvas.drawPath(bp.shift(const Offset(0, -1.5)), bandHighlight);
    }
  }

  void _drawParticle(
    Canvas canvas,
    Size size,
    Camera3D cam,
    DebrisParticle p,
  ) {
    final sp = project(Vec3(p.x, p.y, p.z), cam, size);
    if (sp == null) return;
    final distZ = p.z - cam.z;
    final scale = (size.height * Balance.cameraFovFactor / distZ) * p.size;
    final alpha = (1.0 - p.age / p.maxAge).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = applyFog(p.color, distZ).withValues(alpha: alpha);

    canvas.save();
    canvas.translate(sp.dx, sp.dy);
    canvas.rotate(p.rot);
    if (p.kind == DebrisKind.plank) {
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: scale * 2.2, height: scale * 0.55),
        paint,
      );
    } else if (p.kind == DebrisKind.snowPuff) {
      canvas.drawCircle(Offset.zero, scale * 0.9, paint);
    } else {
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: scale, height: scale * 0.8),
        paint,
      );
    }
    canvas.restore();
  }

  void _drawPopup(
    Canvas canvas,
    Size size,
    Camera3D cam,
    FloatingWorldPopup pop,
  ) {
    final sp = project(Vec3(pop.x, pop.y, pop.z), cam, size);
    if (sp == null) return;
    final alpha = (1.0 - pop.age / pop.maxAge).clamp(0.0, 1.0);

    final tp = TextPainter(
      text: TextSpan(
        text: pop.showGear ? '⚙ ${pop.text}' : pop.text,
        style: TextStyle(
          color: pop.color.withValues(alpha: alpha),
          fontSize: 20,
          fontWeight: FontWeight.w900,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: 0.75 * alpha),
              offset: const Offset(0, 2),
              blurRadius: 3,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(sp.dx - tp.width / 2, sp.dy - tp.height / 2));
  }

  void _drawSpeedLines(Canvas canvas, Size size, double strength) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45 * strength)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final cx = size.width / 2;
    final cy = size.height * 0.25;
    for (int i = 0; i < 16; i++) {
      final a = (i / 16) * math.pi * 2;
      final r0 = size.width * 0.42;
      final r1 = size.width * 0.78;
      canvas.drawLine(
        Offset(cx + math.cos(a) * r0, cy + math.sin(a) * r0),
        Offset(cx + math.cos(a) * r1, cy + math.sin(a) * r1),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant WorldPainter oldDelegate) => true;
}
