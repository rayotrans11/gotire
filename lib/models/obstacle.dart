import 'package:flutter/material.dart';

enum ObstacleType {
  cone,
  barrier,
  barrel,
  car,
  boulder,
  boostPad,
}

extension ObstacleSpecs on ObstacleType {
  double get speedLoss {
    switch (this) {
      case ObstacleType.cone:
        return 1.0;
      case ObstacleType.barrier:
        return 2.5;
      case ObstacleType.barrel:
        return 3.0;
      case ObstacleType.car:
        return 6.0;
      case ObstacleType.boulder:
        return 8.0;
      case ObstacleType.boostPad:
        return 0.0;
    }
  }

  double get halfWidth {
    switch (this) {
      case ObstacleType.cone:
        return 0.35;
      case ObstacleType.barrier:
        return 1.0;
      case ObstacleType.barrel:
        return 0.45;
      case ObstacleType.car:
        return 0.95;
      case ObstacleType.boulder:
        return 0.85;
      case ObstacleType.boostPad:
        return 0.9;
    }
  }

  bool get isBoost => this == ObstacleType.boostPad;
  bool get isHeavy => this == ObstacleType.car || this == ObstacleType.boulder;
}

class Obstacle {
  final int id;
  final ObstacleType type;
  double x;
  double z;
  final Color tint;
  bool hit;

  // Fly-away / tumble state after impact.
  double hitTime;
  double vx;
  double vy;
  double vz;
  double rotX;
  double rotZ;
  double rotVx;
  double rotVz;
  double yOffset;

  Obstacle({
    required this.id,
    required this.type,
    required this.x,
    required this.z,
    required this.tint,
    this.hit = false,
    this.hitTime = 0.0,
    this.vx = 0.0,
    this.vy = 0.0,
    this.vz = 0.0,
    this.rotX = 0.0,
    this.rotZ = 0.0,
    this.rotVx = 0.0,
    this.rotVz = 0.0,
    this.yOffset = 0.0,
  });

  double get halfWidth => type.halfWidth;
}
