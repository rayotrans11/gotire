import 'dart:math' as math;
import 'dart:ui';

import '../core/balance.dart';

enum DebrisKind { plank, chunk, spark, snowPuff, confetti }

class DebrisParticle {
  double x;
  double y;
  double z;
  double vx;
  double vy;
  double vz;
  double size;
  double rot;
  double rotSpeed;
  double age;
  double maxAge;
  Color color;
  DebrisKind kind;

  DebrisParticle({
    required this.x,
    required this.y,
    required this.z,
    required this.vx,
    required this.vy,
    required this.vz,
    required this.size,
    required this.rot,
    required this.rotSpeed,
    required this.color,
    required this.kind,
    this.age = 0.0,
    this.maxAge = Balance.debrisLifetime,
  });

  bool get isAlive => age < maxAge;
}

/// Floating world-space feedback popup (e.g., "+2", "BOOST!").
class FloatingWorldPopup {
  double x;
  double y;
  double z;
  double age;
  final double maxAge;
  final String text;
  final Color color;
  final bool showGear;

  FloatingWorldPopup({
    required this.x,
    required this.y,
    required this.z,
    required this.text,
    required this.color,
    this.showGear = false,
    this.age = 0.0,
    this.maxAge = 0.85,
  });

  bool get isAlive => age < maxAge;
}

class ParticleSystem {
  final List<DebrisParticle> particles = <DebrisParticle>[];
  final List<FloatingWorldPopup> popups = <FloatingWorldPopup>[];
  final math.Random _rng = math.Random();

  void clear() {
    particles.clear();
    popups.clear();
  }

  void spawnSmash({
    required double x,
    required double z,
    required Color primary,
    required Color secondary,
    required DebrisKind kind,
    required int count,
    required double forwardSpeed,
  }) {
    for (int i = 0; i < count; i++) {
      final spread = (_rng.nextDouble() * 2 - 1) * 6.5;
      final up = 4.0 + _rng.nextDouble() * 7.5;
      final fwd = forwardSpeed * (0.25 + _rng.nextDouble() * 0.45);
      particles.add(DebrisParticle(
        x: x + (_rng.nextDouble() - 0.5) * 0.6,
        y: 0.4 + _rng.nextDouble() * 0.9,
        z: z + (_rng.nextDouble() - 0.5) * 0.3,
        vx: spread,
        vy: up,
        vz: fwd,
        size: kind == DebrisKind.plank
            ? 0.28 + _rng.nextDouble() * 0.25
            : 0.16 + _rng.nextDouble() * 0.22,
        rot: _rng.nextDouble() * math.pi * 2,
        rotSpeed: (_rng.nextDouble() * 2 - 1) * 12.0,
        color: i.isEven ? primary : secondary,
        kind: kind,
        maxAge: Balance.debrisLifetime,
      ));
    }
  }

  void spawnSnowTrail(double x, double z, double speed) {
    if (speed < 4.0 || particles.length > 140) return;
    particles.add(DebrisParticle(
      x: x + (_rng.nextDouble() - 0.5) * 0.45,
      y: 0.15,
      z: z - 0.5,
      vx: (_rng.nextDouble() - 0.5) * 1.4,
      vy: 1.0 + _rng.nextDouble() * 1.5,
      vz: -1.5,
      size: 0.14 + _rng.nextDouble() * 0.14,
      rot: 0,
      rotSpeed: 0,
      color: const Color(0xFFFFFFFF),
      kind: DebrisKind.snowPuff,
      maxAge: 0.45,
    ));
  }

  void spawnPopup({
    required double x,
    required double y,
    required double z,
    required String text,
    required Color color,
    bool showGear = false,
  }) {
    popups.add(FloatingWorldPopup(
      x: x,
      y: y,
      z: z,
      text: text,
      color: color,
      showGear: showGear,
    ));
  }

  void update(double dt) {
    for (int i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      p.age += dt;
      if (!p.isAlive) {
        particles.removeAt(i);
        continue;
      }
      if (p.kind != DebrisKind.snowPuff) {
        p.vy -= Balance.gravity * dt;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.z += p.vz * dt;
      p.rot += p.rotSpeed * dt;
      if (p.y < 0.08 && p.vy < 0) {
        p.y = 0.08;
        p.vy *= -0.35;
        p.vx *= 0.72;
        p.vz *= 0.72;
      }
    }

    for (int i = popups.length - 1; i >= 0; i--) {
      final pop = popups[i];
      pop.age += dt;
      if (!pop.isAlive) {
        popups.removeAt(i);
        continue;
      }
      pop.y += 2.2 * dt;
    }
  }
}
