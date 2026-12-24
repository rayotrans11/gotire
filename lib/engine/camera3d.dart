import 'dart:math' as math;
import 'dart:ui';

import '../core/balance.dart';
import '../core/theme.dart';

/// Immutable 3D vector in world meters (x = right, y = up, z = forward).
class Vec3 {
  final double x;
  final double y;
  final double z;

  const Vec3(this.x, this.y, this.z);

  Vec3 operator +(Vec3 o) => Vec3(x + o.x, y + o.y, z + o.z);
  Vec3 operator -(Vec3 o) => Vec3(x - o.x, y - o.y, z - o.z);
  Vec3 operator *(double s) => Vec3(x * s, y * s, z * s);

  double dot(Vec3 o) => x * o.x + y * o.y + z * o.z;

  Vec3 cross(Vec3 o) => Vec3(
        y * o.z - z * o.y,
        z * o.x - x * o.z,
        x * o.y - y * o.x,
      );

  double get length => math.sqrt(x * x + y * y + z * z);

  Vec3 normalized() {
    final len = length;
    if (len < 1e-9) return const Vec3(0, 1, 0);
    return Vec3(x / len, y / len, z / len);
  }
}

/// Simple forward-looking perspective camera matching the spec projection.
class Camera3D {
  double x;
  double y;
  double z;
  double shakeX;
  double shakeY;

  Camera3D({
    this.x = 0.0,
    this.y = Balance.aimCameraHeight,
    this.z = -Balance.aimCameraBack,
    this.shakeX = 0.0,
    this.shakeY = 0.0,
  });

  double get effX => x + shakeX;
  double get effY => y + shakeY;

  void snapToAim(double tireX, double tireZ) {
    x = tireX * 0.4;
    y = Balance.aimCameraHeight;
    z = tireZ - Balance.aimCameraBack;
    shakeX = 0.0;
    shakeY = 0.0;
  }

  void followTire({
    required double tireX,
    required double tireZ,
    required double dt,
    required double shakeAmount,
    required math.Random rng,
  }) {
    final targetX = tireX * 0.68;
    final t = (1.0 - math.exp(-7.5 * dt)).clamp(0.0, 1.0);
    x += (targetX - x) * t;
    y = Balance.rollCameraHeight;
    z = tireZ - Balance.rollCameraBack;
    if (shakeAmount > 0.001) {
      shakeX = (rng.nextDouble() * 2 - 1) * shakeAmount;
      shakeY = (rng.nextDouble() * 2 - 1) * shakeAmount * 0.7;
    } else {
      shakeX = 0.0;
      shakeY = 0.0;
    }
  }
}

/// Returns null if the point is behind the near plane.
Offset? project(Vec3 p, Camera3D cam, Size s) {
  final z = p.z - cam.z;
  if (z < Balance.nearPlane) return null;
  final f = s.height * Balance.cameraFovFactor;
  return Offset(
    s.width / 2 + f * (p.x - cam.effX) / z,
    s.height * Balance.horizonRatio - f * (p.y - cam.effY) / z,
  );
}

/// Clips a 3D convex polygon against the near plane `z - cam.z >= nearPlane`.
List<Vec3> clipToNearPlane(List<Vec3> poly, Camera3D cam) {
  if (poly.isEmpty) return const <Vec3>[];
  final nearZ = cam.z + Balance.nearPlane;
  final out = <Vec3>[];
  Vec3 prev = poly.last;
  bool prevIn = prev.z >= nearZ;
  for (final curr in poly) {
    final currIn = curr.z >= nearZ;
    if (currIn) {
      if (!prevIn) {
        final denom = curr.z - prev.z;
        final t = denom.abs() < 1e-9 ? 0.0 : (nearZ - prev.z) / denom;
        out.add(Vec3(
          prev.x + (curr.x - prev.x) * t,
          prev.y + (curr.y - prev.y) * t,
          nearZ,
        ));
      }
      out.add(curr);
    } else if (prevIn) {
      final denom = curr.z - prev.z;
      final t = denom.abs() < 1e-9 ? 0.0 : (nearZ - prev.z) / denom;
      out.add(Vec3(
        prev.x + (curr.x - prev.x) * t,
        prev.y + (curr.y - prev.y) * t,
        nearZ,
      ));
    }
    prev = curr;
    prevIn = currIn;
  }
  return out;
}

/// Spec lighting direction: normalize(-0.4, 1, -0.5).
final Vec3 kLightDir = const Vec3(-0.4, 1.0, -0.5).normalized();

/// Blends a color toward the sky horizon fog between 60 m and 180 m.
Color applyFog(Color color, double distZ, {Color fogColor = AppTheme.fog}) {
  if (distZ <= Balance.fogStart) return color;
  if (distZ >= Balance.fogEnd) return fogColor;
  final t = (distZ - Balance.fogStart) / (Balance.fogEnd - Balance.fogStart);
  return Color.lerp(color, fogColor, t.clamp(0.0, 1.0)) ?? color;
}

/// Computes directional Lambert shade matching spec:
/// brightness = 0.55 + 0.45 * max(0, dot(normal, lightDir)).
Color shadeFace(Color baseColor, Vec3 normal, double distZ,
    {bool emissive = false}) {
  final n = normal.normalized();
  final d = math.max(0.0, n.dot(kLightDir));
  final brightness = emissive ? 0.92 + 0.08 * d : 0.55 + 0.45 * d;
  final r = ((baseColor.r * 255.0) * brightness).clamp(0.0, 255.0).round();
  final g = ((baseColor.g * 255.0) * brightness).clamp(0.0, 255.0).round();
  final b = ((baseColor.b * 255.0) * brightness).clamp(0.0, 255.0).round();
  final a = (baseColor.a * 255.0).round();
  return applyFog(Color.fromARGB(a, r, g, b), distZ);
}

/// Returns true if a projected 2D triangle/polygon is front-facing in screen
/// space (clockwise vs counter-clockwise winding check).
bool isFrontFacing(Vec3 p0, Vec3 p1, Vec3 p2, Camera3D cam) {
  final n = (p1 - p0).cross(p2 - p0);
  final view = Vec3(cam.effX - p0.x, cam.effY - p0.y, cam.z - p0.z);
  return n.dot(view) > 0;
}
