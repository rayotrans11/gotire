import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/balance.dart';
import '../models/obstacle.dart';
import 'camera3d.dart';
import 'particles.dart';
import 'track_generator.dart';

enum RunPhase {
  idle,
  aiming,
  rolling,
  finishing, // brief wobble/fall or finish-wall celebration before result
  done,
}

enum ImpactEventKind {
  none,
  smallHit,
  bigHit,
  boost,
  edgeBump,
  finishWall,
}

class ImpactEvent {
  final ImpactEventKind kind;
  final Obstacle? obstacle;

  const ImpactEvent(this.kind, [this.obstacle]);
}

/// Self-contained fixed-step physics simulation (pure Dart for unit testing).
class TirePhysics {
  RunPhase phase = RunPhase.idle;
  int tier = 1;
  int powerLvl = 0;
  int gripLvl = 0;

  // Aim state.
  double aimAngle = 0.0; // radians, [-maxAimAngleRad, +maxAimAngleRad]
  double charge = 0.0; // [0, 1]

  // Tire kinematics.
  double x = 0.0;
  double y = Balance.tireRadius;
  double z = 0.0;
  double vx = 0.0;
  double vy = 0.0;
  double speed = 0.0;
  double spinAngle = 0.0;
  double leanAngle = 0.0;
  double wobbleAngle = 0.0;
  double targetX = 0.0;
  bool steeringActive = false;

  // Timers & counters.
  double edgeCooldown = 0.0;
  double finishTimer = 0.0;
  double boostTimer = 0.0;
  double cameraShake = 0.0;
  double runElapsed = 0.0;
  int smashedCount = 0;
  bool reachedFinish = false;

  // World references.
  late GeneratedTrack track;
  final Camera3D camera = Camera3D();
  final ParticleSystem particles = ParticleSystem();
  final math.Random _rng = math.Random();
  double _accumulator = 0.0;
  double _snowTimer = 0.0;

  /// Speed ribbon history points (world positions) for glossy trail behind tire.
  final List<Vec3> trailPoints = <Vec3>[];
  double _trailTimer = 0.0;

  TirePhysics({int seed = 42}) {
    track = TrackGenerator.generate(seed);
    camera.snapToAim(0.0, 0.0);
  }

  void resetForRun({
    required int seed,
    required int tier,
    required int powerLvl,
    required int gripLvl,
    List<Obstacle>? customObstacles,
  }) {
    this.tier = tier;
    this.powerLvl = powerLvl;
    this.gripLvl = gripLvl;
    phase = RunPhase.idle;
    aimAngle = 0.0;
    charge = 0.0;
    x = 0.0;
    y = Balance.tireRadius;
    z = 0.0;
    vx = 0.0;
    vy = 0.0;
    speed = 0.0;
    spinAngle = 0.0;
    leanAngle = 0.0;
    wobbleAngle = 0.0;
    targetX = 0.0;
    steeringActive = false;
    edgeCooldown = 0.0;
    finishTimer = 0.0;
    boostTimer = 0.0;
    cameraShake = 0.0;
    runElapsed = 0.0;
    smashedCount = 0;
    reachedFinish = false;
    _accumulator = 0.0;
    _snowTimer = 0.0;
    _trailTimer = 0.0;
    trailPoints.clear();
    particles.clear();

    if (customObstacles != null) {
      track = GeneratedTrack(
        seed: seed,
        obstacles: customObstacles,
        rowZs: const <double>[],
        scenery: const <TrackSceneryItem>[],
      );
    } else {
      track = TrackGenerator.generate(seed);
    }
    camera.snapToAim(0.0, 0.0);
  }

  void startAiming() {
    if (phase == RunPhase.idle) {
      phase = RunPhase.aiming;
    }
  }

  void updateAim({required double angleRad, required double pullCharge}) {
    aimAngle = angleRad.clamp(-Balance.maxAimAngleRad, Balance.maxAimAngleRad);
    charge = pullCharge.clamp(0.0, 1.0);
  }

  void cancelAim() {
    aimAngle = 0.0;
    charge = 0.0;
    phase = RunPhase.idle;
  }

  /// Launches the tire. Returns false if charge < 0.15 (cancelled).
  bool launch() {
    if (charge < Balance.minLaunchCharge) {
      cancelAim();
      return false;
    }
    final v0 = Balance.launchSpeed(
      powerLvl: powerLvl,
      tier: tier,
      charge: charge,
    );
    speed = v0;
    vx = v0 * math.sin(aimAngle) * Balance.aimVxFactor;
    targetX = x;
    steeringActive = false;
    phase = RunPhase.rolling;
    runElapsed = 0.0;
    trailPoints.clear();
    return true;
  }

  void setSteerTarget(double worldX) {
    targetX = worldX.clamp(-Balance.tireMaxX, Balance.tireMaxX);
    steeringActive = true;
  }

  void clearSteerTarget() {
    steeringActive = false;
  }

  /// Advances the simulation with a fixed 1/120 s accumulator (frame dt capped
  /// at 0.1 s). Returns any impact events fired during this frame.
  List<ImpactEvent> updateFrame(double rawDt) {
    final dt = rawDt.clamp(0.0, Balance.maxFrameDt);
    _accumulator += dt;
    final events = <ImpactEvent>[];
    while (_accumulator >= Balance.fixedDt) {
      final evt = stepFixed(Balance.fixedDt);
      if (evt.kind != ImpactEventKind.none) {
        events.add(evt);
      }
      _accumulator -= Balance.fixedDt;
    }
    return events;
  }

  /// Single fixed physics step (also called directly by unit tests).
  ImpactEvent stepFixed(double dt) {
    ImpactEvent event = const ImpactEvent(ImpactEventKind.none);

    if (cameraShake > 0) {
      cameraShake = math.max(0.0, cameraShake - dt * 1.8);
    }
    if (boostTimer > 0) {
      boostTimer = math.max(0.0, boostTimer - dt);
    }

    // Update flying hit obstacles and debris even during finish.
    _updateHitObstacles(dt);
    particles.update(dt);

    if (phase == RunPhase.idle || phase == RunPhase.aiming) {
      // Pull tire slightly backward in slingshot while charging.
      z = -charge * 1.6;
      x = aimAngle * 1.2;
      camera.snapToAim(0.0, 0.0);
      return event;
    }

    if (phase == RunPhase.finishing) {
      finishTimer += dt;
      if (reachedFinish) {
        spinAngle += dt * 4.0;
        if (finishTimer >= 0.85) {
          phase = RunPhase.done;
        }
      } else {
        // Tire wobbles and falls over gently.
        wobbleAngle = (finishTimer / 0.85).clamp(0.0, 1.0) * (math.pi * 0.48);
        y = Balance.tireRadius * math.cos(wobbleAngle).abs().clamp(0.28, 1.0);
        if (finishTimer >= 0.85) {
          phase = RunPhase.done;
        }
      }
      camera.followTire(
        tireX: x,
        tireZ: z,
        dt: dt,
        shakeAmount: cameraShake,
        rng: _rng,
      );
      return event;
    }

    if (phase != RunPhase.rolling) return event;

    runElapsed += dt;
    if (edgeCooldown > 0) edgeCooldown = math.max(0.0, edgeCooldown - dt);

    // Steering eases toward targetX capped at 7 m/s sideways.
    if (steeringActive) {
      final dx = targetX - x;
      final desiredVx = (dx * 6.5).clamp(-Balance.maxSideSpeed, Balance.maxSideSpeed);
      final blend = (1.0 - math.exp(-14.0 * dt)).clamp(0.0, 1.0);
      vx += (desiredVx - vx) * blend;
    } else {
      // Gradually damp sideways drift after release.
      vx *= math.exp(-2.8 * dt);
    }

    // Spec physics equations.
    final prevZ = z;
    final decel = Balance.friction(gripLvl);
    speed = math.max(0.0, speed - decel * dt);
    z += speed * dt;
    x += vx * dt;

    // Spin & steering lean.
    spinAngle += (speed / Balance.tireRadius) * dt;
    final desiredLean = (-vx / Balance.maxSideSpeed) * 0.28;
    leanAngle += (desiredLean - leanAngle) * (1.0 - math.exp(-10.0 * dt));

    // Bounce vertical motion (e.g., boulder impact).
    if (y > Balance.tireRadius || vy > 0) {
      vy -= Balance.gravity * 1.15 * dt;
      y += vy * dt;
      if (y <= Balance.tireRadius) {
        y = Balance.tireRadius;
        vy = vy.abs() > 2.0 ? -vy * 0.28 : 0.0;
      }
    }

    // Clamp to road edges with 5% penalty at most once per 0.5 s.
    if (x < -Balance.tireMaxX || x > Balance.tireMaxX) {
      x = x.clamp(-Balance.tireMaxX, Balance.tireMaxX);
      vx = -vx * 0.25;
      if (edgeCooldown <= 0.0) {
        speed *= (1.0 - Balance.edgePenaltyRatio);
        edgeCooldown = Balance.edgePenaltyCooldown;
        cameraShake = math.max(cameraShake, 0.14);
        event = const ImpactEvent(ImpactEventKind.edgeBump);
      }
    }

    // Swept obstacle collision (prevZ < obstacle.z && z >= obstacle.z).
    for (final obs in track.obstacles) {
      if (obs.hit) continue;
      if (prevZ < obs.z && z >= obs.z) {
        final overlap = (x - obs.x).abs() <
            Balance.tireHalfWidth + obs.halfWidth;
        if (overlap) {
          event = _handleCollision(obs);
        }
      }
    }

    // Trail & snow spray.
    _trailTimer += dt;
    if (_trailTimer >= 0.025 && speed > 4.0) {
      _trailTimer = 0.0;
      trailPoints.add(Vec3(x, 0.08, z - 0.35));
      if (trailPoints.length > 18) trailPoints.removeAt(0);
    }
    _snowTimer += dt;
    if (_snowTimer >= 0.045) {
      _snowTimer = 0.0;
      particles.spawnSnowTrail(x, z, speed);
    }

    // Finish conditions.
    if (z >= Balance.maxDistance) {
      z = Balance.maxDistance;
      reachedFinish = true;
      phase = RunPhase.finishing;
      finishTimer = 0.0;
      cameraShake = 0.45;
      particles.spawnSmash(
        x: x,
        z: z,
        primary: const Color(0xFFFFD54F),
        secondary: const Color(0xFFFF5252),
        kind: DebrisKind.confetti,
        count: 28,
        forwardSpeed: -6.0,
      );
      event = const ImpactEvent(ImpactEventKind.finishWall);
    } else if (speed <= Balance.minStopSpeed) {
      speed = 0.0;
      phase = RunPhase.finishing;
      finishTimer = 0.0;
    }

    camera.followTire(
      tireX: x,
      tireZ: z,
      dt: dt,
      shakeAmount: cameraShake,
      rng: _rng,
    );

    return event;
  }

  ImpactEvent _handleCollision(Obstacle obs) {
    obs.hit = true;
    obs.hitTime = 0.0;

    if (obs.type.isBoost) {
      speed += Balance.boostGain;
      boostTimer = 0.9;
      particles.spawnPopup(
        x: obs.x,
        y: 1.6,
        z: obs.z,
        text: 'BOOST!',
        color: const Color(0xFF39FFCA),
      );
      return ImpactEvent(ImpactEventKind.boost, obs);
    }

    smashedCount++;
    final loss = Balance.actualSpeedLoss(
      baseLoss: obs.type.speedLoss,
      tier: tier,
      powerLvl: powerLvl,
    );
    speed = math.max(0.0, speed - loss);

    final pushSide = (obs.x - x) >= 0 ? 1.0 : -1.0;
    obs.vx = pushSide * (5.5 + _rng.nextDouble() * 4.5);
    obs.vy = 5.5 + _rng.nextDouble() * 4.5;
    obs.vz = math.max(10.0, speed * 0.85);
    obs.rotVx = (_rng.nextDouble() * 2 - 1) * 7.5;
    obs.rotVz = pushSide * (4.0 + _rng.nextDouble() * 5.0);

    switch (obs.type) {
      case ObstacleType.cone:
        particles.spawnSmash(
          x: obs.x,
          z: obs.z,
          primary: const Color(0xFFFF6D1F),
          secondary: Colors.white,
          kind: DebrisKind.chunk,
          count: 5,
          forwardSpeed: speed,
        );
        cameraShake = math.max(cameraShake, 0.08);
      case ObstacleType.barrier:
        particles.spawnSmash(
          x: obs.x,
          z: obs.z,
          primary: const Color(0xFFFF6D1F),
          secondary: const Color(0xFFF5F5F5),
          kind: DebrisKind.plank,
          count: 10,
          forwardSpeed: speed,
        );
        cameraShake = math.max(cameraShake, 0.16);
      case ObstacleType.barrel:
        particles.spawnSmash(
          x: obs.x,
          z: obs.z,
          primary: obs.tint,
          secondary: const Color(0xFF37474F),
          kind: DebrisKind.chunk,
          count: 8,
          forwardSpeed: speed,
        );
        cameraShake = math.max(cameraShake, 0.22);
      case ObstacleType.car:
        obs.vx = pushSide * 10.5;
        obs.vy = 6.2;
        particles.spawnSmash(
          x: obs.x,
          z: obs.z,
          primary: obs.tint,
          secondary: const Color(0xFFFFD54F),
          kind: DebrisKind.chunk,
          count: 14,
          forwardSpeed: speed,
        );
        cameraShake = math.max(cameraShake, 0.42);
      case ObstacleType.boulder:
        vy = 8.0; // tire bounces
        obs.vx = pushSide * 3.5;
        obs.vy = 2.6;
        particles.spawnSmash(
          x: obs.x,
          z: obs.z,
          primary: const Color(0xFF8C929A),
          secondary: const Color(0xFFCFD8DC),
          kind: DebrisKind.chunk,
          count: 12,
          forwardSpeed: speed,
        );
        cameraShake = math.max(cameraShake, 0.48);
      case ObstacleType.boostPad:
        break;
    }

    particles.spawnPopup(
      x: obs.x,
      y: 1.4,
      z: obs.z,
      text: '+2',
      color: const Color(0xFFFFC93C),
      showGear: true,
    );

    return ImpactEvent(
      obs.type.isHeavy ? ImpactEventKind.bigHit : ImpactEventKind.smallHit,
      obs,
    );
  }

  void _updateHitObstacles(double dt) {
    for (final obs in track.obstacles) {
      if (!obs.hit || obs.type.isBoost) continue;
      if (obs.hitTime >= Balance.debrisLifetime) continue;
      obs.hitTime += dt;
      obs.vy -= Balance.gravity * dt;
      obs.x += obs.vx * dt;
      obs.yOffset += obs.vy * dt;
      obs.z += obs.vz * dt;
      obs.rotX += obs.rotVx * dt;
      obs.rotZ += obs.rotVz * dt;
      if (obs.yOffset < 0.0) {
        obs.yOffset = 0.0;
        obs.vy *= -0.3;
        obs.vx *= 0.8;
        obs.vz *= 0.8;
      }
    }
  }
}
