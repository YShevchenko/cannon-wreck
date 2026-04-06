import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

/// Cannon - visual component only (not a physics body)
/// Represents the cannon at the bottom that fires cannonballs
class Cannon extends Component {
  final Vector2 cannonPosition;
  Vector2? aimTarget;

  Cannon({
    required this.cannonPosition,
  });

  @override
  void render(Canvas canvas) {
    // Draw cannon base
    final basePaint = Paint()
      ..color = const Color(0xFF37474F)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset.zero, 0.4, basePaint);

    // Draw cannon barrel pointing toward aim target
    if (aimTarget != null) {
      final direction = (aimTarget! - cannonPosition).normalized();
      final barrelLength = 0.8;

      final barrelPaint = Paint()
        ..color = const Color(0xFF546E7A)
        ..strokeWidth = 0.3
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset.zero,
        Offset(direction.x * barrelLength, direction.y * barrelLength),
        barrelPaint,
      );
    }

    // Draw cannon rim
    final rimPaint = Paint()
      ..color = const Color(0xFF455A64)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.1;

    canvas.drawCircle(Offset.zero, 0.4, rimPaint);
  }

  void updateAim(Vector2? target) {
    aimTarget = target;
  }
}
