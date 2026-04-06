import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

/// Block physics component - destructible target
/// Uses Forge2D for realistic rigid body physics and collision response
class Block extends BodyComponent {
  final Vector2 position;
  final Vector2 size;
  final Color color;
  bool destroyed = false;

  Block({
    required this.position,
    required this.size,
    required this.color,
  }) : super(priority: 50);

  @override
  Body createBody() {
    final bodyDef = BodyDef(
      position: position,
      type: BodyType.dynamic, // Blocks can move and react to impacts
    );

    final body = world.createBody(bodyDef);

    final shape = PolygonShape()
      ..setAsBox(
        size.x / 2,
        size.y / 2,
        Vector2.zero(),
        0,
      );

    final fixtureDef = FixtureDef(
      shape,
      density: 1.0,
      friction: 0.5,
      restitution: 0.2,
    );

    body.createFixture(fixtureDef);
    return body;
  }

  @override
  void render(Canvas canvas) {
    if (destroyed) {
      // Render destroyed block as fading/smaller
      final paint = Paint()
        ..color = color.withValues(alpha: 0.3)
        ..style = PaintingStyle.fill;

      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: size.x * 2,
        height: size.y * 2,
      );

      canvas.drawRect(rect, paint);
      return;
    }

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: size.x * 2,
      height: size.y * 2,
    );

    // Draw shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.1);

    canvas.drawRect(
      rect.shift(const Offset(0.05, 0.05)),
      shadowPaint,
    );

    // Draw block
    canvas.drawRect(rect, paint);

    // Draw border for definition
    final borderPaint = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.05;

    canvas.drawRect(rect, borderPaint);
  }

  void markDestroyed() {
    destroyed = true;
    // Make block kinematic (no longer affected by physics) but still exists for rendering
    body.setType(BodyType.kinematic);
    body.linearVelocity = Vector2.zero();
  }
}
