import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../engine/camera3d.dart';
import '../models/obstacle.dart';
import 'mesh.dart';

/// Draws all 6 obstacle types with glossy low-poly 3D shading matching the
/// screenshot style (striped barriers, bright parked cars, barrels, cones,
/// boulders, boost pads).
class ObstacleRenderer {
  ObstacleRenderer._();

  static void drawObstacle(
    Canvas canvas,
    Size size,
    Camera3D cam,
    Obstacle obs,
  ) {
    final distZ = obs.z - cam.z;
    if (distZ < 0.5 || distZ > 180.0) return;

    // Shadow on the road (skip for boost pad).
    if (!obs.type.isBoost) {
      RenderUtil.drawOvalShadow(
        canvas,
        size,
        cam,
        x: obs.x,
        z: obs.z,
        radiusX: obs.halfWidth * 1.05,
        radiusZ: obs.halfWidth * 0.75,
        opacity: (0.28 * (1.0 - (obs.yOffset / 5.0).clamp(0.0, 0.85))),
      );
    }

    switch (obs.type) {
      case ObstacleType.cone:
        _drawCone(canvas, size, cam, obs, distZ);
      case ObstacleType.barrier:
        _drawBarrier(canvas, size, cam, obs, distZ);
      case ObstacleType.barrel:
        _drawBarrel(canvas, size, cam, obs, distZ);
      case ObstacleType.car:
        _drawCar(canvas, size, cam, obs, distZ);
      case ObstacleType.boulder:
        _drawBoulder(canvas, size, cam, obs, distZ);
      case ObstacleType.boostPad:
        _drawBoostPad(canvas, size, cam, obs, distZ);
    }
  }

  static void _drawCone(
    Canvas canvas,
    Size size,
    Camera3D cam,
    Obstacle obs,
    double distZ,
  ) {
    final baseY = obs.yOffset;
    final pBase = project(Vec3(obs.x, baseY, obs.z), cam, size);
    final pTop = project(Vec3(obs.x, baseY + 1.05, obs.z), cam, size);
    final pRight = project(Vec3(obs.x + 0.36, baseY, obs.z), cam, size);
    if (pBase == null || pTop == null || pRight == null) return;

    final h = (pBase.dy - pTop.dy).abs();
    final hw = (pRight.dx - pBase.dx).abs().clamp(2.0, 90.0);

    canvas.save();
    canvas.translate(pBase.dx, pBase.dy);
    if (obs.hit) canvas.rotate(obs.rotZ);

    // Base square.
    canvas.drawRect(
      Rect.fromCenter(center: Offset(0, -h * 0.05), width: hw * 2.1, height: h * 0.12),
      Paint()..color = applyFog(const Color(0xFF2F343A), distZ),
    );
    // Orange cone body.
    final path = Path()
      ..moveTo(-hw * 0.85, -h * 0.08)
      ..lineTo(-hw * 0.2, -h)
      ..lineTo(hw * 0.2, -h)
      ..lineTo(hw * 0.85, -h * 0.08)
      ..close();
    canvas.drawPath(path, Paint()..color = applyFog(const Color(0xFFFF6D1F), distZ));

    // White reflective band.
    final band = Path()
      ..moveTo(-hw * 0.56, -h * 0.44)
      ..lineTo(-hw * 0.36, -h * 0.72)
      ..lineTo(hw * 0.36, -h * 0.72)
      ..lineTo(hw * 0.56, -h * 0.44)
      ..close();
    canvas.drawPath(band, Paint()..color = applyFog(const Color(0xFFF7FAFC), distZ));

    canvas.restore();
  }

  static void _drawBarrel(
    Canvas canvas,
    Size size,
    Camera3D cam,
    Obstacle obs,
    double distZ,
  ) {
    final baseY = obs.yOffset;
    final pBase = project(Vec3(obs.x, baseY, obs.z), cam, size);
    final pTop = project(Vec3(obs.x, baseY + 1.25, obs.z), cam, size);
    final pRight = project(Vec3(obs.x + 0.44, baseY, obs.z), cam, size);
    if (pBase == null || pTop == null || pRight == null) return;

    final h = (pBase.dy - pTop.dy).abs().clamp(3.0, 260.0);
    final hw = (pRight.dx - pBase.dx).abs().clamp(2.0, 140.0);

    canvas.save();
    canvas.translate(pBase.dx, pBase.dy - h * 0.5);
    if (obs.hit) canvas.rotate(obs.rotZ);

    final rect = Rect.fromCenter(center: Offset.zero, width: hw * 2, height: h);
    final bodyColor = applyFog(obs.tint, distZ);
    final darkColor = applyFog(Color.lerp(obs.tint, Colors.black, 0.35)!, distZ);
    final lightColor = applyFog(Color.lerp(obs.tint, Colors.white, 0.25)!, distZ);

    // Cylindrical horizontal gradient.
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(hw * 0.2)),
      Paint()
        ..shader = LinearGradient(
          colors: [darkColor, lightColor, bodyColor, darkColor],
          stops: const [0.0, 0.28, 0.6, 1.0],
        ).createShader(rect),
    );

    // Top lid ellipse.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, -h * 0.46),
        width: hw * 1.98,
        height: (hw * 0.46).clamp(2.0, 48.0),
      ),
      Paint()..color = applyFog(Color.lerp(obs.tint, Colors.white, 0.12)!, distZ),
    );

    // Metal rib bands.
    final ribPaint = Paint()
      ..color = darkColor.withValues(alpha: 0.72)
      ..strokeWidth = (h * 0.04).clamp(1.0, 4.0);
    canvas.drawLine(Offset(-hw, -h * 0.18), Offset(hw, -h * 0.18), ribPaint);
    canvas.drawLine(Offset(-hw, h * 0.18), Offset(hw, h * 0.18), ribPaint);

    // Subtle "BARREL" stripe text when large/close (matches screenshot 2!).
    if (hw > 20 && distZ < 55) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'BARREL',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: (hw * 0.42).clamp(8.0, 28.0),
            fontWeight: FontWeight.w900,
            letterSpacing: 0.6,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    }

    canvas.restore();
  }

  static void _drawBarrier(
    Canvas canvas,
    Size size,
    Camera3D cam,
    Obstacle obs,
    double distZ,
  ) {
    final baseY = obs.yOffset;
    final hw = obs.halfWidth;
    final x = obs.x;
    final z = obs.z;

    // Legs.
    final legColor = applyFog(const Color(0xFF9AA3AB), distZ);
    final legPaint = Paint()
      ..color = legColor
      ..strokeWidth = (4.0 * (40.0 / math.max(12.0, distZ))).clamp(1.2, 6.0);
    for (final lx in [-hw * 0.8, hw * 0.8]) {
      final b = project(Vec3(x + lx, baseY, z), cam, size);
      final t = project(Vec3(x + lx, baseY + 1.25, z), cam, size);
      if (b != null && t != null) {
        canvas.drawLine(b, t, legPaint);
      }
    }

    // Two horizontal striped planks.
    for (final py in [baseY + 0.55, baseY + 1.05]) {
      final bl = project(Vec3(x - hw, py - 0.14, z), cam, size);
      final br = project(Vec3(x + hw, py - 0.14, z), cam, size);
      final tr = project(Vec3(x + hw, py + 0.14, z), cam, size);
      final tl = project(Vec3(x - hw, py + 0.14, z), cam, size);
      if (bl == null || br == null || tr == null || tl == null) continue;

      final rect = Rect.fromPoints(tl, br);
      canvas.drawRect(rect, Paint()..color = applyFog(Colors.white, distZ));

      final stripes = 6;
      final sw = rect.width / stripes;
      final orange = applyFog(const Color(0xFFFF6D1F), distZ);
      final stripePaint = Paint()..color = orange;
      for (int i = 0; i < stripes; i += 2) {
        final sx = rect.left + i * sw;
        final path = Path()
          ..moveTo(sx, rect.bottom)
          ..lineTo(sx + sw * 0.3, rect.top)
          ..lineTo(sx + sw * 1.1, rect.top)
          ..lineTo(sx + sw * 0.8, rect.bottom)
          ..close();
        canvas.drawPath(path, stripePaint);
      }
      canvas.drawRect(
        rect,
        Paint()
          ..color = applyFog(const Color(0xFF454D55), distZ)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
  }

  static void _drawCar(
    Canvas canvas,
    Size size,
    Camera3D cam,
    Obstacle obs,
    double distZ,
  ) {
    final baseY = obs.yOffset;
    final x = obs.x;
    final z = obs.z;
    final hw = 0.92;
    final bodyColor = obs.tint;
    final darkBody = Color.lerp(bodyColor, Colors.black, 0.28)!;
    final lightBody = Color.lerp(bodyColor, Colors.white, 0.18)!;

    // Lower body box.
    final bodyFaces = RenderUtil.boxFaces(
      cx: x,
      cy: baseY + 0.56,
      cz: z + 0.8,
      hx: hw,
      hy: 0.36,
      hz: 1.5,
      color: bodyColor,
      topColor: lightBody,
      frontColor: bodyColor,
      sideColor: darkBody,
    );
    // Cabin box.
    final cabinFaces = RenderUtil.boxFaces(
      cx: x,
      cy: baseY + 1.12,
      cz: z + 1.05,
      hx: hw * 0.8,
      hy: 0.28,
      hz: 0.82,
      color: bodyColor,
      topColor: lightBody,
      frontColor: const Color(0xFF1F3647), // windshield
      sideColor: const Color(0xFF284359),
    );

    for (final f in bodyFaces) {
      RenderUtil.drawFace(canvas, size, cam, f, distZOverride: distZ);
    }
    for (final f in cabinFaces) {
      RenderUtil.drawFace(canvas, size, cam, f, distZOverride: distZ);
    }

    // Wheels, headlights, grille on front face.
    final wL = project(Vec3(x - hw * 0.78, baseY + 0.22, z - 0.72), cam, size);
    final wR = project(Vec3(x + hw * 0.78, baseY + 0.22, z - 0.72), cam, size);
    final hL = project(Vec3(x - hw * 0.65, baseY + 0.58, z - 0.72), cam, size);
    final hR = project(Vec3(x + hw * 0.65, baseY + 0.58, z - 0.72), cam, size);
    final gL = project(Vec3(x - hw * 0.4, baseY + 0.44, z - 0.72), cam, size);
    final gR = project(Vec3(x + hw * 0.4, baseY + 0.44, z - 0.72), cam, size);
    if (wL == null || wR == null || hL == null || hR == null) return;

    final wheelR = ((wR.dx - wL.dx).abs() * 0.14).clamp(1.5, 22.0);
    final wheelPaint = Paint()..color = applyFog(const Color(0xFF1A1E24), distZ);
    canvas.drawRect(
      Rect.fromCenter(center: wL, width: wheelR * 1.3, height: wheelR * 1.6),
      wheelPaint,
    );
    canvas.drawRect(
      Rect.fromCenter(center: wR, width: wheelR * 1.3, height: wheelR * 1.6),
      wheelPaint,
    );

    final headPaint = Paint()..color = applyFog(const Color(0xFFFFF8C4), distZ);
    canvas.drawOval(
      Rect.fromCenter(center: hL, width: wheelR * 1.5, height: wheelR * 0.75),
      headPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: hR, width: wheelR * 1.5, height: wheelR * 0.75),
      headPaint,
    );

    if (gL != null && gR != null) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset((gL.dx + gR.dx) * 0.5, gL.dy),
          width: (gR.dx - gL.dx).abs(),
          height: wheelR * 0.65,
        ),
        Paint()..color = applyFog(const Color(0xFF14181F), distZ),
      );
    }
  }

  static void _drawBoulder(
    Canvas canvas,
    Size size,
    Camera3D cam,
    Obstacle obs,
    double distZ,
  ) {
    final baseY = obs.yOffset;
    final pBase = project(Vec3(obs.x, baseY + 0.05, obs.z), cam, size);
    final pTop = project(Vec3(obs.x, baseY + 1.55, obs.z), cam, size);
    final pRight = project(Vec3(obs.x + 0.88, baseY + 0.6, obs.z), cam, size);
    if (pBase == null || pTop == null || pRight == null) return;

    final h = (pBase.dy - pTop.dy).abs().clamp(4.0, 220.0);
    final hw = (pRight.dx - pBase.dx).abs().clamp(4.0, 180.0);

    final pts = <Offset>[
      Offset(pBase.dx - hw * 0.92, pBase.dy - h * 0.1),
      Offset(pBase.dx - hw * 1.0, pBase.dy - h * 0.55),
      Offset(pBase.dx - hw * 0.45, pBase.dy - h * 0.96),
      Offset(pBase.dx + hw * 0.35, pBase.dy - h * 0.98),
      Offset(pBase.dx + hw * 0.96, pBase.dy - h * 0.58),
      Offset(pBase.dx + hw * 0.88, pBase.dy - h * 0.08),
    ];

    final path = Path()..addPolygon(pts, true);
    canvas.drawPath(path, Paint()..color = applyFog(const Color(0xFF838A92), distZ));

    // Lighter sunlit top facet (snow dusted).
    final cap = Path()
      ..addPolygon([
        pts[1],
        pts[2],
        pts[3],
        pts[4],
        Offset(pBase.dx + hw * 0.1, pBase.dy - h * 0.58),
        Offset(pBase.dx - hw * 0.3, pBase.dy - h * 0.48),
      ], true);
    canvas.drawPath(cap, Paint()..color = applyFog(const Color(0xFFC2CCD4), distZ));

    // Dark side facet.
    final shade = Path()
      ..addPolygon([
        Offset(pBase.dx + hw * 0.1, pBase.dy - h * 0.58),
        pts[4],
        pts[5],
        pts[0],
      ], true);
    canvas.drawPath(shade, Paint()..color = applyFog(const Color(0xFF5D646B), distZ));
  }

  static void _drawBoostPad(
    Canvas canvas,
    Size size,
    Camera3D cam,
    Obstacle obs,
    double distZ,
  ) {
    final hw = obs.halfWidth;
    final p0 = project(Vec3(obs.x - hw, 0.03, obs.z - 1.5), cam, size);
    final p1 = project(Vec3(obs.x + hw, 0.03, obs.z - 1.5), cam, size);
    final p2 = project(Vec3(obs.x + hw, 0.03, obs.z + 1.5), cam, size);
    final p3 = project(Vec3(obs.x - hw, 0.03, obs.z + 1.5), cam, size);
    if (p0 == null || p1 == null || p2 == null || p3 == null) return;

    final path = Path()..addPolygon([p0, p1, p2, p3], true);
    canvas.drawPath(
      path,
      Paint()..color = applyFog(const Color(0xFF00D8A4), distZ),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = applyFog(const Color(0xFFE0FFF5), distZ)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Three glowing forward chevrons.
    final chevPaint = Paint()
      ..color = applyFog(const Color(0xFFFFFFFF), distZ)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (3.5 * (35.0 / math.max(12.0, distZ))).clamp(1.2, 5.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final dz in [-0.85, 0.0, 0.85]) {
      final l = project(Vec3(obs.x - hw * 0.55, 0.04, obs.z + dz - 0.25), cam, size);
      final m = project(Vec3(obs.x, 0.04, obs.z + dz + 0.35), cam, size);
      final r = project(Vec3(obs.x + hw * 0.55, 0.04, obs.z + dz - 0.25), cam, size);
      if (l != null && m != null && r != null) {
        final cp = Path()
          ..moveTo(l.dx, l.dy)
          ..lineTo(m.dx, m.dy)
          ..lineTo(r.dx, r.dy);
        canvas.drawPath(cp, chevPaint);
      }
    }
  }
}
