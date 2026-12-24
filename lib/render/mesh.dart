import 'dart:ui';

import '../core/balance.dart';
import '../engine/camera3d.dart';

class Face3D {
  final List<Vec3> verts;
  final Color color;
  final bool cullBack;
  final bool emissive;

  const Face3D({
    required this.verts,
    required this.color,
    this.cullBack = true,
    this.emissive = false,
  });
}

class Mesh3D {
  final List<Face3D> faces;

  const Mesh3D(this.faces);
}

/// Reusable renderer helpers with cached Paint objects for smooth 60 fps.
class RenderUtil {
  RenderUtil._();

  static final Paint fillPaint = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  static final Paint strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;

  static final Paint shadowPaint = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  static final Path scratchPath = Path();

  /// Builds a box mesh centered at (cx, cy, cz) with half-extents (hx, hy, hz).
  static List<Face3D> boxFaces({
    required double cx,
    required double cy,
    required double cz,
    required double hx,
    required double hy,
    required double hz,
    required Color color,
    Color? topColor,
    Color? frontColor,
    Color? sideColor,
  }) {
    final p000 = Vec3(cx - hx, cy - hy, cz - hz);
    final p100 = Vec3(cx + hx, cy - hy, cz - hz);
    final p110 = Vec3(cx + hx, cy + hy, cz - hz);
    final p010 = Vec3(cx - hx, cy + hy, cz - hz);
    final p001 = Vec3(cx - hx, cy - hy, cz + hz);
    final p101 = Vec3(cx + hx, cy - hy, cz + hz);
    final p111 = Vec3(cx + hx, cy + hy, cz + hz);
    final p011 = Vec3(cx - hx, cy + hy, cz + hz);

    return <Face3D>[
      // Front face (facing camera, -z).
      Face3D(verts: [p000, p010, p110, p100], color: frontColor ?? color),
      // Back face (+z).
      Face3D(verts: [p101, p111, p011, p001], color: color),
      // Left (-x).
      Face3D(verts: [p001, p011, p010, p000], color: sideColor ?? color),
      // Right (+x).
      Face3D(verts: [p100, p110, p111, p101], color: sideColor ?? color),
      // Top (+y).
      Face3D(verts: [p010, p011, p111, p110], color: topColor ?? color),
    ];
  }

  /// Draws a single 3D face with near-plane clipping, backface culling,
  /// Lambert shading, and fog.
  static void drawFace(
    Canvas canvas,
    Size size,
    Camera3D cam,
    Face3D face, {
    double distZOverride = -1.0,
    Color? outlineColor,
    double outlineWidth = 0.0,
  }) {
    final verts = face.verts;
    if (verts.length < 3) return;

    if (face.cullBack && !isFrontFacing(verts[0], verts[1], verts[2], cam)) {
      return;
    }

    final clipped = clipToNearPlane(verts, cam);
    if (clipped.length < 3) return;

    double avgZ = 0.0;
    for (final v in clipped) {
      avgZ += v.z - cam.z;
    }
    avgZ /= clipped.length;
    if (distZOverride < 0 && avgZ > Balance.fogEnd) return;
    final distZ = distZOverride >= 0 ? distZOverride : avgZ;

    final path = scratchPath..reset();
    bool started = false;
    for (final v in clipped) {
      final p = project(v, cam, size);
      if (p == null) return;
      if (!started) {
        path.moveTo(p.dx, p.dy);
        started = true;
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();

    final normal = (verts[1] - verts[0]).cross(verts[2] - verts[0]);
    fillPaint.color = shadeFace(face.color, normal, distZ, emissive: face.emissive);
    canvas.drawPath(path, fillPaint);

    if (outlineColor != null && outlineWidth > 0) {
      strokePaint
        ..color = outlineColor
        ..strokeWidth = outlineWidth;
      canvas.drawPath(path, strokePaint);
    }
  }

  /// Draws a soft oval ground shadow at world (x, y=0.02, z).
  static void drawOvalShadow(
    Canvas canvas,
    Size size,
    Camera3D cam, {
    required double x,
    required double z,
    required double radiusX,
    required double radiusZ,
    double opacity = 0.28,
  }) {
    final distZ = z - cam.z;
    if (distZ < Balance.nearPlane || distZ > Balance.fogEnd) return;
    final center = project(Vec3(x, 0.02, z), cam, size);
    final edgeX = project(Vec3(x + radiusX, 0.02, z), cam, size);
    final edgeZ = project(Vec3(x, 0.02, z + radiusZ), cam, size);
    if (center == null || edgeX == null || edgeZ == null) return;

    final rx = (edgeX.dx - center.dx).abs().clamp(2.0, 260.0);
    final ry = ((edgeZ.dy - center.dy).abs() * 1.4).clamp(1.5, 90.0);
    final fogFactor = distZ <= Balance.fogStart
        ? 1.0
        : (1.0 - (distZ - Balance.fogStart) / (Balance.fogEnd - Balance.fogStart))
            .clamp(0.0, 1.0);

    shadowPaint.color = Color.fromRGBO(18, 28, 38, opacity * fogFactor);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
      shadowPaint,
    );
  }
}
