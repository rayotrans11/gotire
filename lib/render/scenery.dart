import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/balance.dart';
import '../engine/camera3d.dart';
import '../engine/track_generator.dart';
import 'mesh.dart';

/// Draws snowy mountains, pine trees, faceted rocks, snowy bushes, lake patches,
/// red distance signs, and the concrete bullseye target wall at 4000 m.
class SceneryRenderer {
  SceneryRenderer._();

  static void drawBackdropMountains(Canvas canvas, Size size, Camera3D cam) {
    final horizonY = size.height * Balance.horizonRatio;
    final shift = -(cam.effX * 2.2) % 120.0;

    // Distant hazy blue-white mountain ridge.
    final farPath = Path()..moveTo(0, horizonY + 12);
    for (double x = -120; x <= size.width + 120; x += 64) {
      final ridge = 18 + 26 * (0.5 + 0.5 * math.sin((x - shift) * 0.017));
      farPath.lineTo(x + shift, horizonY - ridge);
    }
    farPath
      ..lineTo(size.width, horizonY + 16)
      ..lineTo(0, horizonY + 16)
      ..close();
    canvas.drawPath(farPath, Paint()..color = const Color(0xFFC9DEE6));

    // Right-side snowy rocky cliff (iconic silhouette from screenshot 1 & 2!).
    final cliff = Path()
      ..moveTo(size.width * 0.62, horizonY + 6)
      ..lineTo(size.width * 0.72, horizonY - 48)
      ..lineTo(size.width * 0.85, horizonY - 72)
      ..lineTo(size.width, horizonY - 90)
      ..lineTo(size.width, horizonY + 18)
      ..close();
    canvas.drawPath(cliff, Paint()..color = const Color(0xFFB5A99A));

    // Snow cap draping over right cliff.
    final cap = Path()
      ..moveTo(size.width * 0.69, horizonY - 38)
      ..lineTo(size.width * 0.72, horizonY - 48)
      ..lineTo(size.width * 0.85, horizonY - 72)
      ..lineTo(size.width, horizonY - 90)
      ..lineTo(size.width, horizonY - 56)
      ..lineTo(size.width * 0.82, horizonY - 46)
      ..close();
    canvas.drawPath(cap, Paint()..color = const Color(0xFFEEF4F8));

    // Left-side snow mound/ridge.
    final leftHill = Path()
      ..moveTo(0, horizonY - 22)
      ..lineTo(size.width * 0.14, horizonY - 12)
      ..lineTo(size.width * 0.28, horizonY + 6)
      ..lineTo(0, horizonY + 10)
      ..close();
    canvas.drawPath(leftHill, Paint()..color = const Color(0xFFDDEAF0));
  }

  static void drawItem(
    Canvas canvas,
    Size size,
    Camera3D cam,
    TrackSceneryItem item,
  ) {
    final distZ = item.z - cam.z;
    if (distZ < Balance.nearPlane || distZ > Balance.fogEnd) return;

    switch (item.kind) {
      case 0:
        _drawPineTree(canvas, size, cam, item, distZ);
      case 1:
        _drawRock(canvas, size, cam, item, distZ);
      case 2:
        _drawSnowyBush(canvas, size, cam, item, distZ);
      case 3:
        _drawLakePatch(canvas, size, cam, item, distZ);
    }
  }

  static void _drawPineTree(
    Canvas canvas,
    Size size,
    Camera3D cam,
    TrackSceneryItem item,
    double distZ,
  ) {
    final base = project(Vec3(item.x, 0.0, item.z), cam, size);
    final top = project(Vec3(item.x, 5.2 * item.scale, item.z), cam, size);
    if (base == null || top == null) return;
    final h = (base.dy - top.dy).abs().clamp(4.0, 320.0);
    final w = h * 0.42;

    RenderUtil.drawOvalShadow(
      canvas,
      size,
      cam,
      x: item.x,
      z: item.z,
      radiusX: 1.4 * item.scale,
      radiusZ: 0.9 * item.scale,
      opacity: 0.18,
    );

    // Trunk.
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(base.dx, base.dy - h * 0.10),
        width: (w * 0.18).clamp(1.5, 16.0),
        height: h * 0.22,
      ),
      Paint()..color = applyFog(const Color(0xFF5D4037), distZ),
    );

    // 3 stacked cones with snow caps.
    final leafColor = applyFog(const Color(0xFF2E5942), distZ);
    final leafDark = applyFog(const Color(0xFF1E3E2E), distZ);
    final snowCap = applyFog(const Color(0xFFEEF4F8), distZ);

    for (int i = 0; i < 3; i++) {
      final tierBottom = base.dy - h * (0.18 + i * 0.24);
      final tierTop = tierBottom - h * (0.36 - i * 0.04);
      final tw = w * (1.0 - i * 0.22);

      final cone = Path()
        ..moveTo(base.dx, tierTop)
        ..lineTo(base.dx - tw, tierBottom)
        ..lineTo(base.dx + tw, tierBottom)
        ..close();
      canvas.drawPath(cone, Paint()..color = leafColor);

      final rightShade = Path()
        ..moveTo(base.dx, tierTop)
        ..lineTo(base.dx + tw * 0.12, tierBottom)
        ..lineTo(base.dx + tw, tierBottom)
        ..close();
      canvas.drawPath(rightShade, Paint()..color = leafDark);

      final cap = Path()
        ..moveTo(base.dx, tierTop)
        ..lineTo(base.dx - tw * 0.56, tierTop + (tierBottom - tierTop) * 0.45)
        ..lineTo(base.dx, tierTop + (tierBottom - tierTop) * 0.36)
        ..lineTo(base.dx + tw * 0.56, tierTop + (tierBottom - tierTop) * 0.45)
        ..close();
      canvas.drawPath(cap, Paint()..color = snowCap);
    }
  }

  static void _drawRock(
    Canvas canvas,
    Size size,
    Camera3D cam,
    TrackSceneryItem item,
    double distZ,
  ) {
    final base = project(Vec3(item.x, 0.0, item.z), cam, size);
    final top = project(Vec3(item.x, 1.3 * item.scale, item.z), cam, size);
    if (base == null || top == null) return;
    final h = (base.dy - top.dy).abs().clamp(3.0, 140.0);
    final w = h * 1.15;

    final pts = <Offset>[
      Offset(base.dx - w, base.dy),
      Offset(base.dx - w * 0.72, base.dy - h * 0.78),
      Offset(base.dx + w * 0.12, base.dy - h),
      Offset(base.dx + w * 0.92, base.dy - h * 0.56),
      Offset(base.dx + w, base.dy),
    ];
    canvas.drawPath(
      Path()..addPolygon(pts, true),
      Paint()..color = applyFog(const Color(0xFF9EA6AD), distZ),
    );
    canvas.drawPath(
      Path()
        ..addPolygon([
          pts[1],
          pts[2],
          Offset(base.dx + w * 0.48, base.dy - h * 0.62),
          Offset(base.dx - w * 0.18, base.dy - h * 0.52),
        ], true),
      Paint()..color = applyFog(const Color(0xFFEEF4F8), distZ),
    );
  }

  static void _drawSnowyBush(
    Canvas canvas,
    Size size,
    Camera3D cam,
    TrackSceneryItem item,
    double distZ,
  ) {
    final base = project(Vec3(item.x, 0.0, item.z), cam, size);
    final top = project(Vec3(item.x, 1.0 * item.scale, item.z), cam, size);
    if (base == null || top == null) return;
    final r = ((base.dy - top.dy).abs() * 0.65).clamp(2.5, 58.0);

    final bodyColor = applyFog(const Color(0xFFCBB1B5), distZ);
    final frostColor = applyFog(const Color(0xFFF5F8FB), distZ);
    canvas.drawCircle(Offset(base.dx - r * 0.6, base.dy - r * 0.45), r * 0.7,
        Paint()..color = bodyColor);
    canvas.drawCircle(Offset(base.dx + r * 0.6, base.dy - r * 0.45), r * 0.7,
        Paint()..color = bodyColor);
    canvas.drawCircle(
        Offset(base.dx, base.dy - r * 0.72), r * 0.85, Paint()..color = frostColor);
  }

  static void _drawLakePatch(
    Canvas canvas,
    Size size,
    Camera3D cam,
    TrackSceneryItem item,
    double distZ,
  ) {
    final hw = item.scale * 1.4;
    final hz = item.scale * 1.1;
    final p0 = project(Vec3(item.x - hw, 0.01, item.z - hz), cam, size);
    final p1 = project(Vec3(item.x + hw, 0.01, item.z - hz), cam, size);
    final p2 = project(Vec3(item.x + hw, 0.01, item.z + hz), cam, size);
    final p3 = project(Vec3(item.x - hw, 0.01, item.z + hz), cam, size);
    if (p0 == null || p1 == null || p2 == null || p3 == null) return;

    canvas.drawPath(
      Path()..addPolygon([p0, p1, p2, p3], true),
      Paint()..color = applyFog(const Color(0xFF1F4D6B), distZ),
    );
  }

  /// Red distance sign on the right side of the road every 100 m (100, 200, ...).
  static void drawDistanceSign(
    Canvas canvas,
    Size size,
    Camera3D cam,
    int meters,
  ) {
    final z = meters.toDouble();
    final distZ = z - cam.z;
    if (distZ < Balance.nearPlane || distZ > Balance.fogEnd) return;

    const sx = 5.4;
    final postBase = project(Vec3(sx, 0.0, z), cam, size);
    final signCenter = project(Vec3(sx, 1.9, z), cam, size);
    final signRight = project(Vec3(sx + 1.05, 1.9, z), cam, size);
    if (postBase == null || signCenter == null || signRight == null) return;

    final hw = (signRight.dx - signCenter.dx).abs().clamp(6.0, 90.0);
    final hh = hw * 0.56;

    // Cream wooden post.
    canvas.drawRect(
      Rect.fromLTRB(
        signCenter.dx - hw * 0.12,
        signCenter.dy,
        signCenter.dx + hw * 0.12,
        postBase.dy,
      ),
      Paint()..color = applyFog(const Color(0xFFEDE2C7), distZ),
    );

    // Rounded orange-red sign board (matches screenshots 1 & 2!).
    final rect = Rect.fromCenter(
      center: signCenter,
      width: hw * 2.0,
      height: hh * 2.0,
    );
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(hh * 0.28));
    canvas.drawRRect(
      rr,
      Paint()..color = applyFog(const Color(0xFFE64A19), distZ),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..color = applyFog(const Color(0xFFFFB28B), distZ)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (hw * 0.08).clamp(0.8, 3.0),
    );

    if (hw >= 11) {
      final tp = TextPainter(
        text: TextSpan(
          text: '$meters',
          style: TextStyle(
            color: applyFog(Colors.white, distZ),
            fontSize: (hh * 0.95).clamp(6.0, 32.0),
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(signCenter.dx - tp.width / 2, signCenter.dy - tp.height / 2),
      );
    }
  }

  /// Large concrete wall with red/white bullseye target at 4000 m.
  static void drawFinishWall(Canvas canvas, Size size, Camera3D cam) {
    final z = Balance.maxDistance;
    final distZ = z - cam.z;
    if (distZ < Balance.nearPlane || distZ > 240.0) return;

    final bl = project(Vec3(-7.0, 0.0, z), cam, size);
    final br = project(Vec3(7.0, 0.0, z), cam, size);
    final tr = project(Vec3(7.0, 14.0, z), cam, size);
    final tl = project(Vec3(-7.0, 14.0, z), cam, size);
    final center = project(Vec3(0.0, 4.2, z - 0.1), cam, size);
    if (bl == null || br == null || tr == null || tl == null || center == null) {
      return;
    }

    final fogDist = distZ.clamp(0.0, 150.0);
    canvas.drawPath(
      Path()..addPolygon([bl, br, tr, tl], true),
      Paint()..color = applyFog(const Color(0xFFD2CEC8), fogDist),
    );

    // Bullseye target rings (red / white / red).
    final r = ((br.dx - bl.dx).abs() * 0.22).clamp(10.0, 160.0);
    canvas.drawCircle(
      center,
      r,
      Paint()..color = applyFog(const Color(0xFFD93829), fogDist),
    );
    canvas.drawCircle(
      center,
      r * 0.66,
      Paint()..color = applyFog(Colors.white, fogDist),
    );
    canvas.drawCircle(
      center,
      r * 0.34,
      Paint()..color = applyFog(const Color(0xFFD93829), fogDist),
    );
  }
}
