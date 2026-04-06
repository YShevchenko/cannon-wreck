import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';
import 'world/cannon_world.dart';

/// Cannon Wreck Flame game with Forge2D physics
/// Handles drag input for aiming and firing, manages camera
class CannonGame extends Forge2DGame with DragCallbacks {
  final int level;
  final VoidCallback onVictory;
  final VoidCallback onGameOver;
  final Function(int) onScoreUpdate;
  final Function(int) onShotsUpdate;

  late CannonWorld gameWorld;
  Vector2? dragStart;
  Vector2? dragEnd;
  bool isDragging = false;

  CannonGame({
    required this.level,
    required this.onVictory,
    required this.onGameOver,
    required this.onScoreUpdate,
    required this.onShotsUpdate,
  }) : super(
    gravity: Vector2(0, 15.0),
    zoom: 20.0,
  );

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Set camera to show the game area
    

    // Create game world and add components to THIS game's world
    gameWorld = CannonWorld(
      level: level,
      onVictory: onVictory,
      onGameOver: onGameOver,
      onScoreUpdate: onScoreUpdate,
      onShotsUpdate: onShotsUpdate,
    );

    // Add game world components directly to the Forge2D world
    await gameWorld.loadInto(world);
  }

  @override
  void onDragStart(DragStartEvent event) {
    final worldPos = screenToWorld(event.localPosition);
    dragStart = worldPos;
    dragEnd = worldPos;
    isDragging = true;
    gameWorld.updateCannonAim(worldPos);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (!isDragging) return;

    final worldPos = screenToWorld(event.localStartPosition);
    dragEnd = worldPos;
    gameWorld.updateCannonAim(worldPos);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    if (!isDragging || dragEnd == null) return;

    gameWorld.fireCannonball(dragEnd!);

    isDragging = false;
    dragStart = null;
    dragEnd = null;
    gameWorld.updateCannonAim(null);
  }

  @override
  void onPanCancel(DragCancelEvent event) {
    isDragging = false;
    dragStart = null;
    dragEnd = null;
    gameWorld.updateCannonAim(null);
  }

  void resetGame() {
    gameWorld.resetLevel();
    isDragging = false;
    dragStart = null;
    dragEnd = null;
  }

  @override
  Color backgroundColor() => const Color(0xFF263238);
}
