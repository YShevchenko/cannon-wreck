import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:math';

void main() => runApp(const CannonWreckApp());

class CannonWreckApp extends StatelessWidget {
  const CannonWreckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cannon Wreck',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.dark(
          primary: Colors.red.shade700,
          secondary: Colors.orange.shade700,
        ),
      ),
      home: const MenuScreen(),
    );
  }
}

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade900,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sports_baseball, size: 120, color: Colors.red.shade700),
            const SizedBox(height: 24),
            const Text(
              'Cannon Wreck',
              style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'Destroy the blocks!',
              style: TextStyle(fontSize: 24, color: Colors.grey),
            ),
            const SizedBox(height: 48),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const GameScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 64, vertical: 24),
                backgroundColor: Colors.red.shade700,
              ),
              child: const Text('FIRE!', style: TextStyle(fontSize: 28)),
            ),
          ],
        ),
      ),
    );
  }
}

class Block {
  double x;
  double y;
  double vx;
  double vy;
  final Color color;
  bool destroyed;

  Block({
    required this.x,
    required this.y,
    this.vx = 0,
    this.vy = 0,
    required this.color,
    this.destroyed = false,
  });
}

class Cannonball {
  double x;
  double y;
  double vx;
  double vy;

  Cannonball({required this.x, required this.y, required this.vx, required this.vy});
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late AnimationController _controller;
  final Random random = Random();

  List<Block> blocks = [];
  List<Cannonball> cannonballs = [];

  int level = 1;
  int score = 0;
  int shotsLeft = 5;

  final double gravity = 400.0;
  final double cannonX = 50.0;
  final double cannonY = 500.0;

  bool aiming = false;
  Offset? aimStart;
  Offset? aimEnd;

  @override
  void initState() {
    super.initState();
    _generateLevel();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(hours: 1),
    )..repeat();

    _controller.addListener(_updatePhysics);
  }

  void _generateLevel() {
    blocks.clear();

    final colors = [Colors.red, Colors.blue, Colors.green, Colors.yellow, Colors.purple];

    // Create tower of blocks
    final baseX = 250.0;
    final baseY = 500.0;
    final blockSize = 40.0;

    for (int row = 0; row < level + 2; row++) {
      for (int col = 0; col < 3; col++) {
        blocks.add(Block(
          x: baseX + col * (blockSize + 5),
          y: baseY - row * (blockSize + 2),
          color: colors[random.nextInt(colors.length)],
        ));
      }
    }

    setState(() {
      shotsLeft = 5;
    });
  }

  void _updatePhysics() {
    const dt = 0.016;

    setState(() {
      // Update cannonballs
      for (var ball in cannonballs) {
        ball.vy += gravity * dt;
        ball.x += ball.vx * dt;
        ball.y += ball.vy * dt;
      }

      // Update blocks
      for (var block in blocks) {
        if (!block.destroyed) {
          block.vy += gravity * dt;
          block.x += block.vx * dt;
          block.y += block.vy * dt;

          // Ground collision
          if (block.y > 520) {
            block.y = 520;
            block.vy = 0;
            block.vx *= 0.8; // Friction
          }
        }
      }

      // Check collisions
      _checkCollisions();

      // Remove off-screen cannonballs
      cannonballs.removeWhere((ball) => ball.y > 600 || ball.x < 0 || ball.x > 400);

      // Remove destroyed blocks
      blocks.removeWhere((block) => block.destroyed && block.y > 600);

      // Check win condition
      if (blocks.where((b) => !b.destroyed).isEmpty) {
        _nextLevel();
      }
    });
  }

  void _checkCollisions() {
    for (var ball in cannonballs) {
      for (var block in blocks) {
        if (block.destroyed) continue;

        final dx = ball.x - (block.x + 20);
        final dy = ball.y - (block.y + 20);
        final distance = sqrt(dx * dx + dy * dy);

        if (distance < 30) {
          // Hit!
          block.destroyed = true;
          block.vx = ball.vx * 0.5;
          block.vy = ball.vy * 0.5;
          score += 10;
          HapticFeedback.mediumImpact();
        }
      }
    }
  }

  void _fire() {
    if (aimStart == null || aimEnd == null || shotsLeft <= 0) return;

    final dx = aimStart!.dx - aimEnd!.dx;
    final dy = aimStart!.dy - aimEnd!.dy;

    setState(() {
      cannonballs.add(Cannonball(
        x: cannonX,
        y: cannonY,
        vx: dx * 2,
        vy: dy * 2,
      ));
      shotsLeft--;
      aiming = false;
      aimStart = null;
      aimEnd = null;
    });

    // Check game over
    if (shotsLeft == 0 && blocks.where((b) => !b.destroyed).isNotEmpty) {
      Future.delayed(const Duration(seconds: 2), () {
        if (blocks.where((b) => !b.destroyed).isNotEmpty) {
          _gameOver();
        }
      });
    }
  }

  void _nextLevel() {
    setState(() {
      level++;
      _generateLevel();
    });
  }

  void _gameOver() {
    _controller.stop();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Game Over!'),
        content: Text('Final Score: $score\nLevel: $level'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('MENU'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                level = 1;
                score = 0;
                _generateLevel();
                _controller.repeat();
              });
            },
            child: const Text('RETRY'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade900,
      appBar: AppBar(
        backgroundColor: Colors.red.shade700,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Level $level'),
            Text('Score: $score'),
            Text('Shots: $shotsLeft'),
          ],
        ),
      ),
      body: GestureDetector(
        onPanStart: (details) {
          setState(() {
            aiming = true;
            aimStart = details.localPosition;
            aimEnd = details.localPosition;
          });
        },
        onPanUpdate: (details) {
          setState(() {
            aimEnd = details.localPosition;
          });
        },
        onPanEnd: (details) {
          _fire();
        },
        child: Stack(
          children: [
            // Ground
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 80,
                color: Colors.brown.shade800,
              ),
            ),

            // Cannon
            Positioned(
              left: cannonX - 20,
              bottom: 80,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.grey.shade800,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.sports_baseball, color: Colors.white),
              ),
            ),

            // Aim line
            if (aiming && aimStart != null && aimEnd != null)
              CustomPaint(
                size: Size(MediaQuery.of(context).size.width, MediaQuery.of(context).size.height),
                painter: AimLinePainter(start: aimStart!, end: aimEnd!),
              ),

            // Blocks
            ...blocks.map((block) {
              if (block.destroyed && block.y > 600) return const SizedBox.shrink();

              return Positioned(
                left: block.x,
                top: block.y,
                child: Opacity(
                  opacity: block.destroyed ? 0.5 : 1.0,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: block.color,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(2, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),

            // Cannonballs
            ...cannonballs.map((ball) {
              return Positioned(
                left: ball.x - 10,
                top: ball.y - 10,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),

            // Instructions
            if (cannonballs.isEmpty && shotsLeft == 5)
              Positioned(
                top: 50,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'DRAG TO AIM & FIRE',
                      style: TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AimLinePainter extends CustomPainter {
  final Offset start;
  final Offset end;

  AimLinePainter({required this.start, required this.end});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.red.withOpacity(0.5)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    canvas.drawLine(start, end, paint);

    // Draw arrowhead
    final paint2 = Paint()
      ..color = Colors.red.withOpacity(0.5)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(end, 8, paint2);
  }

  @override
  bool shouldRepaint(AimLinePainter oldDelegate) => true;
}
