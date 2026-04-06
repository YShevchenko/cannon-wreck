import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';
import 'dart:math';
import '../components/cannonball.dart';
import '../components/block.dart';
import '../components/ground.dart';

/// Cannon Wreck Forge2D World
/// Manages physics simulation, block structures, projectile firing, and destruction
class CannonWorld extends Forge2DWorld {
  final int level;
  final VoidCallback onVictory;
  final VoidCallback onGameOver;
  final Function(int) onScoreUpdate;
  final Function(int) onShotsUpdate;

  late Ground ground;
  final List<Block> blocks = [];
  final List<Cannonball> cannonballs = [];
  final Random random = Random();

  int score = 0;
  int shotsRemaining = 5;
  bool gameActive = true;

  // World dimensions
  final double worldWidth = 14.0;
  final double worldHeight = 20.0;
  final double groundY = 18.0;
  final Vector2 cannonPosition = Vector2(-5.0, 16.5);

  CannonWorld({
    required this.level,
    required this.onVictory,
    required this.onGameOver,
    required this.onScoreUpdate,
    required this.onShotsUpdate,
  }) : super(gravity: Vector2(0, 15.0));

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    ground = Ground(
      position: Vector2(0, groundY),
      width: worldWidth * 2,
    );
    add(ground);

    _generateBlockStructure();
  }

  /// Load all components into an external Forge2DWorld
  Future<void> loadInto(Forge2DWorld targetWorld) async {
    ground = Ground(
      position: Vector2(0, groundY),
      width: worldWidth * 2,
    );
    await targetWorld.add(ground);

    _generateBlockStructureInto(targetWorld);
  }

  void _generateBlockStructureInto(Forge2DWorld targetWorld) {
    final colors = [
      Colors.red, Colors.blue, Colors.green,
      Colors.yellow, Colors.purple, Colors.orange,
    ];

    final baseX = 3.0;
    final baseY = groundY - 0.5;
    final blockWidth = 0.8;
    final blockHeight = 0.4;
    final rows = 3 + level;
    final cols = 3;

    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        final block = Block(
          position: Vector2(
            baseX + col * (blockWidth + 0.05),
            baseY - row * (blockHeight + 0.05),
          ),
          size: Vector2(blockWidth, blockHeight),
          color: colors[(row + col) % colors.length],

        );
        blocks.add(block);
        targetWorld.add(block);
      }
    }
  }

  void _generateBlockStructure() {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.yellow,
      Colors.purple,
      Colors.orange,
    ];

    // Create tower of blocks
    final baseX = 3.0;
    final baseY = groundY - 0.5;
    final blockWidth = 0.8;
    final blockHeight = 0.4;

    final rows = 3 + level; // More rows per level
    final cols = 3;

    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        final block = Block(
          position: Vector2(
            baseX + col * (blockWidth + 0.05),
            baseY - row * (blockHeight + 0.05),
          ),
          size: Vector2(blockWidth, blockHeight),
          color: colors[random.nextInt(colors.length)],
        );

        blocks.add(block);
        add(block);
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (!gameActive) return;

    // Check collisions
    _checkCollisions();

    // Remove off-screen cannonballs
    cannonballs.removeWhere((ball) {
      if (ball.position.y > groundY + 5 || ball.position.x > worldWidth) {
        remove(ball);
        return true;
      }
      return false;
    });

    // Remove destroyed blocks that have fallen off
    blocks.removeWhere((block) {
      if (block.destroyed && block.position.y > groundY + 10) {
        remove(block);
        return true;
      }
      return false;
    });

    // Check victory condition
    final activeBlocks = blocks.where((b) => !b.destroyed).length;
    if (activeBlocks == 0 && cannonballs.isEmpty) {
      _handleVictory();
    }

    // Check game over condition
    if (shotsRemaining == 0 && cannonballs.isEmpty && activeBlocks > 0) {
      _handleGameOver();
    }
  }

  void _checkCollisions() {
    // Check cannonball hitting blocks
    for (final ball in cannonballs) {
      for (final block in blocks) {
        if (block.destroyed) continue;

        // AABB collision check
        final dx = (ball.position.x - block.position.x).abs();
        final dy = (ball.position.y - block.position.y).abs();

        if (dx < ball.radius + block.size.x / 2 &&
            dy < ball.radius + block.size.y / 2) {
          block.markDestroyed();
          _addScore(10);

          // Apply impulse to simulate explosion
          final impulse = ball.body.linearVelocity.normalized() * 5.0;
          block.body.applyLinearImpulse(impulse);
        }
      }
    }
  }

  void fireCannonball(Vector2 targetPosition) {
    if (!gameActive || shotsRemaining <= 0) return;

    // Calculate velocity needed to reach target
    final direction = (targetPosition - cannonPosition).normalized();
    final distance = (targetPosition - cannonPosition).length;
    final speed = min(25.0, distance * 2); // Limit max speed

    final velocity = direction * speed;

    final ball = Cannonball(
      initialPosition: cannonPosition,
      initialVelocity: velocity,
    );

    cannonballs.add(ball);
    add(ball);

    shotsRemaining--;
    onShotsUpdate(shotsRemaining);
  }

  void updateCannonAim(Vector2? target) {
    // Visual feedback could be added here later
  }

  void _addScore(int points) {
    score += points;
    onScoreUpdate(score);
  }

  void _handleVictory() {
    if (!gameActive) return;
    gameActive = false;
    _addScore(100 * level); // Bonus for completing level
    onVictory();
  }

  void _handleGameOver() {
    if (!gameActive) return;
    gameActive = false;
    onGameOver();
  }

  void resetLevel() {
    // Remove all cannonballs
    for (final ball in cannonballs) {
      remove(ball);
    }
    cannonballs.clear();

    // Remove all blocks
    for (final block in blocks) {
      remove(block);
    }
    blocks.clear();

    score = 0;
    shotsRemaining = 5;
    gameActive = true;

    onScoreUpdate(0);
    onShotsUpdate(shotsRemaining);

    // Regenerate structure
    _generateBlockStructure();
  }
}
