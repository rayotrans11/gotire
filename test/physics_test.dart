import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_tire/core/balance.dart';
import 'package:go_tire/engine/physics.dart';
import 'package:go_tire/engine/track_generator.dart';
import 'package:go_tire/models/obstacle.dart';

double _simulateEmptyDistance({
  required int powerLvl,
  required int tier,
  required int gripLvl,
  double charge = 1.0,
}) {
  final p = TirePhysics(seed: 1);
  p.resetForRun(
    seed: 1,
    tier: tier,
    powerLvl: powerLvl,
    gripLvl: gripLvl,
    customObstacles: const <Obstacle>[],
  );
  p.startAiming();
  p.updateAim(angleRad: 0.0, pullCharge: charge);
  expect(p.launch(), isTrue);

  for (int i = 0; i < 60 * 120; i++) {
    p.stepFixed(Balance.fixedDt);
    if (p.phase != RunPhase.rolling) break;
  }
  return p.z;
}

void main() {
  test('higher power level yields a longer distance on empty track', () {
    final low = _simulateEmptyDistance(powerLvl: 0, tier: 1, gripLvl: 0);
    final high = _simulateEmptyDistance(powerLvl: 10, tier: 1, gripLvl: 0);
    expect(high, greaterThan(low));
  });

  test('higher tire tier yields a longer distance on empty track', () {
    final t1 = _simulateEmptyDistance(powerLvl: 0, tier: 1, gripLvl: 0);
    final t5 = _simulateEmptyDistance(powerLvl: 0, tier: 5, gripLvl: 0);
    expect(t5, greaterThan(t1));
  });

  test('charge below 0.15 cancels launch', () {
    final p = TirePhysics(seed: 1);
    p.startAiming();
    p.updateAim(angleRad: 0.0, pullCharge: 0.14);
    expect(p.launch(), isFalse);
    expect(p.phase, RunPhase.idle);
  });

  test('no tunnelling through obstacles at 120 m/s', () {
    final obs = Obstacle(
      id: 1,
      type: ObstacleType.barrier,
      x: 0.0,
      z: 0.5,
      tint: const Color(0xFFFF6D1F),
    );
    final p = TirePhysics(seed: 7);
    p.resetForRun(
      seed: 7,
      tier: 1,
      powerLvl: 0,
      gripLvl: 0,
      customObstacles: <Obstacle>[obs],
    );
    p.phase = RunPhase.rolling;
    p.speed = 120.0;
    p.z = 0.0;
    p.x = 0.0;

    final evt = p.stepFixed(Balance.fixedDt);
    expect(p.z, greaterThan(obs.z));
    expect(obs.hit, isTrue);
    expect(evt.kind, ImpactEventKind.smallHit);
    expect(p.smashedCount, 1);
  });

  test('every generated row has a passable gap >= 2 m across 1000 seeds', () {
    for (int seed = 0; seed < 1000; seed++) {
      final track = TrackGenerator.generate(seed);
      // Group solid obstacles by row z.
      final byRow = <double, List<Obstacle>>{};
      for (final o in track.obstacles) {
        if (o.type.isBoost) continue;
        byRow.putIfAbsent(o.z, () => <Obstacle>[]).add(o);
      }

      for (final rowZ in track.rowZs) {
        final row = byRow[rowZ];
        if (row == null || row.isEmpty) continue;

        final intervals = row
            .map((o) => (o.x - o.halfWidth, o.x + o.halfWidth))
            .toList()
          ..sort((a, b) => a.$1.compareTo(b.$1));

        double cursor = -Balance.roadHalfWidth;
        double maxGap = 0.0;
        for (final (l, r) in intervals) {
          final gap = l - cursor;
          if (gap > maxGap) maxGap = gap;
          if (r > cursor) cursor = r;
        }
        final tailGap = Balance.roadHalfWidth - cursor;
        if (tailGap > maxGap) maxGap = tailGap;

        expect(
          maxGap,
          greaterThanOrEqualTo(Balance.minGapWidth - 0.05),
          reason: 'Seed $seed row $rowZ had maxGap=$maxGap < ${Balance.minGapWidth}',
        );
      }
    }
  });
}
