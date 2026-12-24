import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/balance.dart';
import '../models/obstacle.dart';

class TrackSceneryItem {
  final double x;
  final double z;
  final double scale;
  final int kind; // 0 = pine tree, 1 = rock, 2 = snowy bush, 3 = lake patch
  final double rot;

  const TrackSceneryItem({
    required this.x,
    required this.z,
    required this.scale,
    required this.kind,
    this.rot = 0.0,
  });
}

class GeneratedTrack {
  final int seed;
  final List<Obstacle> obstacles;
  final List<double> rowZs;
  final List<TrackSceneryItem> scenery;

  const GeneratedTrack({
    required this.seed,
    required this.obstacles,
    required this.rowZs,
    required this.scenery,
  });
}

/// Seeded procedural track generator guaranteeing at least a 2 m wide passable
/// gap on every row.
class TrackGenerator {
  TrackGenerator._();

  static const List<Color> _carColors = <Color>[
    Color(0xFF1565D8), // vivid blue (screenshot 1)
    Color(0xFF6A2FA0), // purple (screenshot 1)
    Color(0xFF4AD92B), // bright green (screenshot 2)
    Color(0xFFE53935), // red
    Color(0xFFFFB300), // yellow-orange
  ];

  static const List<Color> _barrelColors = <Color>[
    Color(0xFFCC3B2E), // red barrel
    Color(0xFFD6A92B), // yellow barrel
    Color(0xFF8B939A), // grey concrete barrel
  ];

  static GeneratedTrack generate(int seed) {
    final rng = math.Random(seed);
    final obstacles = <Obstacle>[];
    final rowZs = <double>[];
    final scenery = <TrackSceneryItem>[];
    int nextId = 1;

    double z = Balance.trackEmptyStart;
    double nextBoostZ = Balance.boostSpacing;

    while (z < Balance.maxDistance - 24.0) {
      rowZs.add(z);

      // Reserve a guaranteed passable gap at least 2.0 m wide inside the road.
      final gapWidth = Balance.minGapWidth + rng.nextDouble() * 1.1; // 2.0..3.1
      final minGapCenter = -Balance.roadHalfWidth + gapWidth / 2.0 + 0.15;
      final maxGapCenter = Balance.roadHalfWidth - gapWidth / 2.0 - 0.15;
      final gapCenter =
          minGapCenter + rng.nextDouble() * (maxGapCenter - minGapCenter);
      final gapLeft = gapCenter - gapWidth / 2.0;
      final gapRight = gapCenter + gapWidth / 2.0;

      // Occasional boost pad placed inside the safe gap every ~150 m.
      if (z >= nextBoostZ) {
        obstacles.add(Obstacle(
          id: nextId++,
          type: ObstacleType.boostPad,
          x: gapCenter,
          z: z,
          tint: const Color(0xFF29F0B6),
        ));
        nextBoostZ = z + Balance.boostSpacing + (rng.nextDouble() * 30 - 15);
      }

      // Fill left segment outside the gap.
      _fillSegment(
        rng: rng,
        obstacles: obstacles,
        z: z,
        segLeft: -Balance.roadHalfWidth + 0.25,
        segRight: gapLeft - 0.1,
        nextId: () => nextId++,
      );

      // Fill right segment outside the gap.
      _fillSegment(
        rng: rng,
        obstacles: obstacles,
        z: z,
        segLeft: gapRight + 0.1,
        segRight: Balance.roadHalfWidth - 0.25,
        nextId: () => nextId++,
      );

      final step = Balance.rowSpacingMin +
          rng.nextDouble() * (Balance.rowSpacingMax - Balance.rowSpacingMin);
      z += step;
    }

    // Generate static roadside scenery in chunks up to 4060 m.
    double sz = 12.0;
    while (sz < Balance.maxDistance + 60.0) {
      // Left side tree/bush/rock/lake.
      final leftRoll = rng.nextDouble();
      if (leftRoll < 0.08) {
        scenery.add(TrackSceneryItem(
          x: -11.0 - rng.nextDouble() * 8.0,
          z: sz,
          scale: 3.5 + rng.nextDouble() * 3.0,
          kind: 3, // lake patch
        ));
      } else if (leftRoll < 0.62) {
        scenery.add(TrackSceneryItem(
          x: -6.2 - rng.nextDouble() * 14.0,
          z: sz + rng.nextDouble() * 4.0,
          scale: 0.85 + rng.nextDouble() * 0.75,
          kind: 0, // pine tree
          rot: rng.nextDouble() * math.pi * 2,
        ));
      } else if (leftRoll < 0.82) {
        scenery.add(TrackSceneryItem(
          x: -5.8 - rng.nextDouble() * 9.0,
          z: sz,
          scale: 0.7 + rng.nextDouble() * 0.8,
          kind: 1, // rock
        ));
      } else {
        scenery.add(TrackSceneryItem(
          x: -5.6 - rng.nextDouble() * 7.0,
          z: sz,
          scale: 0.75 + rng.nextDouble() * 0.55,
          kind: 2, // snowy bush
        ));
      }

      // Right side (keep clear of distance signs around x=5.5..6.8).
      final rightRoll = rng.nextDouble();
      if (rightRoll < 0.55) {
        scenery.add(TrackSceneryItem(
          x: 8.6 + rng.nextDouble() * 14.0,
          z: sz + rng.nextDouble() * 4.0,
          scale: 0.85 + rng.nextDouble() * 0.85,
          kind: 0, // pine tree
          rot: rng.nextDouble() * math.pi * 2,
        ));
      } else if (rightRoll < 0.78) {
        scenery.add(TrackSceneryItem(
          x: 8.2 + rng.nextDouble() * 10.0,
          z: sz,
          scale: 0.8 + rng.nextDouble() * 0.9,
          kind: 1, // rock
        ));
      } else {
        scenery.add(TrackSceneryItem(
          x: 7.4 + rng.nextDouble() * 7.0,
          z: sz,
          scale: 0.7 + rng.nextDouble() * 0.5,
          kind: 2, // snowy bush
        ));
      }

      sz += 9.5 + rng.nextDouble() * 6.5;
    }

    return GeneratedTrack(
      seed: seed,
      obstacles: obstacles,
      rowZs: rowZs,
      scenery: scenery,
    );
  }

  static void _fillSegment({
    required math.Random rng,
    required List<Obstacle> obstacles,
    required double z,
    required double segLeft,
    required double segRight,
    required int Function() nextId,
  }) {
    final width = segRight - segLeft;
    if (width < 0.9) return;
    if (rng.nextDouble() < 0.14) return; // Occasional open space.

    final allowHeavy = z >= Balance.heavyObstacleStart;
    final roll = rng.nextDouble();
    ObstacleType type;
    if (allowHeavy && width >= 2.0 && roll < 0.24) {
      type = ObstacleType.car;
    } else if (allowHeavy && width >= 1.8 && roll < 0.42) {
      type = ObstacleType.boulder;
    } else if (width >= 2.1 && roll < 0.62) {
      type = ObstacleType.barrier;
    } else if (roll < 0.82) {
      type = ObstacleType.barrel;
    } else {
      type = ObstacleType.cone;
    }

    final hw = type.halfWidth;
    final usableWidth = width - hw * 2.0;
    if (usableWidth < -0.05) {
      // Fall back to a smaller cone or barrel if tight.
      type = width >= 1.0 ? ObstacleType.barrel : ObstacleType.cone;
    }
    final actualHw = type.halfWidth;
    final minX = segLeft + actualHw;
    final maxX = segRight - actualHw;
    final x = minX >= maxX
        ? (segLeft + segRight) * 0.5
        : minX + rng.nextDouble() * (maxX - minX);

    final Color tint;
    switch (type) {
      case ObstacleType.car:
        tint = _carColors[rng.nextInt(_carColors.length)];
      case ObstacleType.barrel:
        tint = _barrelColors[rng.nextInt(_barrelColors.length)];
      case ObstacleType.cone:
        tint = const Color(0xFFFF6D1F);
      case ObstacleType.barrier:
        tint = const Color(0xFFFF6D1F);
      case ObstacleType.boulder:
        tint = const Color(0xFF8C929A);
      case ObstacleType.boostPad:
        tint = const Color(0xFF29F0B6);
    }

    obstacles.add(Obstacle(
      id: nextId(),
      type: type,
      x: x,
      z: z,
      tint: tint,
    ));

    // Occasionally add a second small cone/barrel next to a wide segment.
    if (width >= 3.2 &&
        (type == ObstacleType.cone || type == ObstacleType.barrel)) {
      final secondX = x < (segLeft + segRight) * 0.5 ? x + 1.2 : x - 1.2;
      if (secondX - 0.45 >= segLeft && secondX + 0.45 <= segRight) {
        obstacles.add(Obstacle(
          id: nextId(),
          type: ObstacleType.barrel,
          x: secondX,
          z: z,
          tint: _barrelColors[rng.nextInt(_barrelColors.length)],
        ));
      }
    }
  }
}
