import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

/// Cannonball physics component
/// Uses Forge2D for realistic projectile motion, gravity, and collisions
class Cannonball extends BodyComponent {
  final double radius;
  final Color color;
  final Vector2 initialPosition;
  final Vector2 initialVelocity;

  Cannonball({
    required this.initialPosition,
    required this.initialVelocity,
    this.radius = 0.25,
    this.color = const Color(0xFF757575),
  }) : super(priority: 100);

  @override
  Body createBody() {
    final bodyDef = BodyDef(
      position: initialPosition,
      type: BodyType.dynamic,
      bullet: true, // Enable continuous collision detection for fast-moving projectiles
    );

    final body = world.createBody(bodyDef);

    final shape = CircleShape()..radius = radius;

    final fixtureDef = FixtureDef(
      shape,
      density: 2.5, // Heavy cannonball
      friction: 0.3,
      restitution: 0.4, // Some bounce
    );

    body.createFixture(fixtureDef);

    // Set initial velocity
    body.linearVelocity = initialVelocity;

    return body;
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Draw shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.15);

    canvas.drawCircle(
      const Offset(0.05, 0.05),
      radius,
      shadowPaint,
    );

    // Draw main ball
    canvas.drawCircle(
      Offset.zero,
      radius,
      paint,
    );

    // Draw highlight for metallic effect
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(-radius * 0.4, -radius * 0.4),
      radius * 0.25,
      highlightPaint,
    );
  }
}
