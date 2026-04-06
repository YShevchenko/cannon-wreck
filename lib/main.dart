import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flame/game.dart';
import 'services/iap_service.dart';
import 'game/cannon_game.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SettingsService.instance.init();

  // Initialize IAP service
  try { await IAPService.instance.initialize(); } catch (_) {}

  runApp(const CannonWreckApp());
}

// ============================================================================
// SETTINGS SERVICE - Reusable across all games
// ============================================================================
class SettingsService {
  static final SettingsService instance = SettingsService._();
  SettingsService._();

  late SharedPreferences _prefs;

  bool soundEnabled = true;
  bool vibrationEnabled = true;
  int highScore = 0;
  int gamesPlayed = 0;
  bool hasSeenTutorial = false;
  Set<String> unlockedAchievements = {};

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    soundEnabled = _prefs.getBool('sound') ?? true;
    vibrationEnabled = _prefs.getBool('vibration') ?? true;
    highScore = _prefs.getInt('highScore') ?? 0;
    gamesPlayed = _prefs.getInt('gamesPlayed') ?? 0;
    hasSeenTutorial = _prefs.getBool('hasSeenTutorial') ?? false;
    unlockedAchievements = (_prefs.getStringList('achievements') ?? []).toSet();
  }

  Future<void> setSoundEnabled(bool value) async {
    soundEnabled = value;
    await _prefs.setBool('sound', value);
  }

  Future<void> setVibrationEnabled(bool value) async {
    vibrationEnabled = value;
    await _prefs.setBool('vibration', value);
  }

  Future<void> saveScore(int score) async {
    gamesPlayed++;
    await _prefs.setInt('gamesPlayed', gamesPlayed);
    if (score > highScore) {
      highScore = score;
      await _prefs.setInt('highScore', score);
    }
  }

  Future<void> markTutorialSeen() async {
    hasSeenTutorial = true;
    await _prefs.setBool('hasSeenTutorial', true);
  }

  Future<void> unlockAchievement(String id) async {
    if (!unlockedAchievements.contains(id)) {
      unlockedAchievements.add(id);
      await _prefs.setStringList('achievements', unlockedAchievements.toList());
    }
  }
}

// ============================================================================
// ACHIEVEMENTS SYSTEM
// ============================================================================
class Achievement {
  final String id;
  final String title;
  final String description;
  final int targetScore;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.targetScore,
  });
}

final List<Achievement> achievements = [
  Achievement(id: 'score_100', title: 'Sharpshooter', description: 'Score 100 points', targetScore: 100),
  Achievement(id: 'score_500', title: 'Demolition Expert', description: 'Score 500 points', targetScore: 500),
  Achievement(id: 'score_1000', title: 'Wrecking Machine', description: 'Score 1000 points', targetScore: 1000),
  Achievement(id: 'score_2000', title: 'Master Destroyer', description: 'Score 2000 points', targetScore: 2000),
];

// ============================================================================
// MAIN APP
// ============================================================================
class CannonWreckApp extends StatelessWidget {
  const CannonWreckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cannon Wreck',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.light(
          primary: Colors.red.shade700,
          secondary: Colors.orange.shade700,
        ),
      ),
      darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.dark(
          primary: Colors.red.shade300,
          secondary: Colors.orange.shade300,
        ),
      ),
      themeMode: ThemeMode.system,
      home: const MenuScreen(),
    );
  }
}

// ============================================================================
// MENU SCREEN - Animated
// ============================================================================
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> with TickerProviderStateMixin {
  late AnimationController _rotateController;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _rotateAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_rotateController);

    _showTutorialIfNeeded();
  }

  void _showTutorialIfNeeded() {
    if (!SettingsService.instance.hasSeenTutorial) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showTutorial();
      });
    }
  }

  void _showTutorial() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.school, color: Colors.red),
            SizedBox(width: 8),
            Text('How to Play'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1. Drag from cannon to aim', style: TextStyle(fontSize: 16)),
            SizedBox(height: 12),
            Text('2. Release to fire cannonball', style: TextStyle(fontSize: 16)),
            SizedBox(height: 12),
            Text('3. Destroy all blocks to advance', style: TextStyle(fontSize: 16)),
            SizedBox(height: 12),
            Text('4. Limited shots - make them count!', style: TextStyle(fontSize: 16)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              SettingsService.instance.markTutorialSeen();
              Navigator.pop(context);
            },
            child: const Text('FIRE AWAY!'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _rotateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade900,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RotationTransition(
                turns: _rotateAnimation,
                child: Icon(Icons.sports_baseball, size: 120, color: Colors.red.shade700),
              ),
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
              const SizedBox(height: 16),
              Text(
                'High Score: ${SettingsService.instance.highScore}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.amber),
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
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SettingsScreen()),
                      );
                    },
                    icon: const Icon(Icons.settings, size: 32),
                    tooltip: 'Settings',
                  ),
                  const SizedBox(width: 16),
                  IconButton(
                    onPressed: _showTutorial,
                    icon: const Icon(Icons.help_outline, size: 32),
                    tooltip: 'How to Play',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// SETTINGS SCREEN
// ============================================================================
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade900,
      appBar: AppBar(
        backgroundColor: Colors.red.shade700,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: SwitchListTile(
              title: const Text('Sound Effects'),
              subtitle: const Text('Play sounds during gameplay'),
              value: SettingsService.instance.soundEnabled,
              onChanged: (value) {
                setState(() {
                  SettingsService.instance.setSoundEnabled(value);
                });
              },
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: SwitchListTile(
              title: const Text('Vibration'),
              subtitle: const Text('Haptic feedback during gameplay'),
              value: SettingsService.instance.vibrationEnabled,
              onChanged: (value) {
                setState(() {
                  SettingsService.instance.setVibrationEnabled(value);
                });
              },
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: const Icon(Icons.emoji_events, color: Colors.amber),
              title: const Text('Achievements'),
              subtitle: Text('${SettingsService.instance.unlockedAchievements.length}/${achievements.length} unlocked'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AchievementsScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: const Icon(Icons.policy),
              title: const Text('Privacy Policy'),
              trailing: const Icon(Icons.open_in_new),
              onTap: () async {
                final url = Uri.parse('https://github.com/yourusername/cannon-wreck/blob/main/PRIVACY_POLICY.md');
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                }
              },
            ),
          ),
          const SizedBox(height: 8),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Version'),
              subtitle: Text('1.0.0'),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// ACHIEVEMENTS SCREEN
// ============================================================================
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade900,
      appBar: AppBar(
        backgroundColor: Colors.red.shade700,
        title: const Text('Achievements'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: achievements.length,
        itemBuilder: (context, index) {
          final achievement = achievements[index];
          final unlocked = SettingsService.instance.unlockedAchievements.contains(achievement.id);

          return Card(
            color: unlocked ? Colors.amber.shade900.withOpacity(0.3) : Colors.grey.shade800,
            child: ListTile(
              leading: Icon(
                unlocked ? Icons.emoji_events : Icons.lock,
                color: unlocked ? Colors.amber : Colors.grey,
                size: 32,
              ),
              title: Text(
                achievement.title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: unlocked ? Colors.white : Colors.grey,
                ),
              ),
              subtitle: Text(
                achievement.description,
                style: TextStyle(color: unlocked ? Colors.white70 : Colors.grey.shade600),
              ),
              trailing: unlocked
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// GAME SCREEN - Forge2D Integration
// ============================================================================
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late CannonGame game;
  int level = 1;
  int score = 0;
  int shotsRemaining = 5;
  bool isPaused = false;
  bool isVictory = false;
  bool isGameOver = false;

  @override
  void initState() {
    super.initState();
    _initializeGame();
  }

  void _initializeGame() {
    game = CannonGame(
      level: level,
      onVictory: _handleVictory,
      onGameOver: _handleGameOver,
      onScoreUpdate: _handleScoreUpdate,
      onShotsUpdate: _handleShotsUpdate,
    );
  }

  void _handleVictory() {
    if (SettingsService.instance.soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    setState(() {
      isVictory = true;
    });
    game.pauseEngine();
    SettingsService.instance.saveScore(score);
    _checkAchievements();
    _nextLevel();
  }

  void _handleGameOver() {
    if (SettingsService.instance.soundEnabled) {
      SystemSound.play(SystemSoundType.alert);
    }
    setState(() {
      isGameOver = true;
    });
    game.pauseEngine();
    SettingsService.instance.saveScore(score);
    _showGameOverDialog();
  }

  void _handleScoreUpdate(int newScore) {
    setState(() {
      score = newScore;
    });
    _checkAchievements();
  }

  void _handleShotsUpdate(int shots) {
    setState(() {
      shotsRemaining = shots;
    });
  }

  void _checkAchievements() {
    for (var achievement in achievements) {
      if (score >= achievement.targetScore) {
        if (!SettingsService.instance.unlockedAchievements.contains(achievement.id)) {
          SettingsService.instance.unlockAchievement(achievement.id);
          _showAchievementPopup(achievement);
        }
      }
    }
  }

  void _showAchievementPopup(Achievement achievement) {
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: 100,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.amber.shade700,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.emoji_events, color: Colors.white, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Achievement!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        achievement.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(overlayEntry);

    Future.delayed(const Duration(seconds: 2), () {
      overlayEntry.remove();
    });

    if (SettingsService.instance.soundEnabled) {
      SystemSound.play(SystemSoundType.alert);
    }
    if (SettingsService.instance.vibrationEnabled) {
      HapticFeedback.mediumImpact();
    }
  }

  void _nextLevel() {
    if (level == 5) {
      _requestRating();
    }

    Future.delayed(const Duration(seconds: 2), () {
      setState(() {
        level++;
        isVictory = false;
        _initializeGame();
      });
    });
  }

  Future<void> _requestRating() async {
    final InAppReview inAppReview = InAppReview.instance;
    if (await inAppReview.isAvailable()) {
      inAppReview.requestReview();
    }
  }

  void _showGameOverDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Game Over!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Final Score: $score', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Level: $level', style: const TextStyle(fontSize: 18)),
            if (score == SettingsService.instance.highScore) ...[
              const SizedBox(height: 12),
              const Text('🏆 New Record!', style: TextStyle(fontSize: 20, color: Colors.amber)),
            ],
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Share.share(
                'I scored $score points in Cannon Wreck! Can you beat my score? #CannonWreck',
                subject: 'Check out my Cannon Wreck score!',
              );
            },
            icon: const Icon(Icons.share),
            label: const Text('Share'),
          ),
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
                isGameOver = false;
                _initializeGame();
              });
            },
            child: const Text('RETRY'),
          ),
        ],
      ),
    );
  }

  void _togglePause() {
    setState(() {
      isPaused = !isPaused;
      if (isPaused) {
        game.pauseEngine();
      } else {
        game.resumeEngine();
      }
    });
  }

  void _quit() {
    SettingsService.instance.saveScore(score);
    Navigator.pop(context);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isVictory) {
      return Scaffold(
        backgroundColor: Colors.grey.shade900,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.emoji_events, size: 80, color: Colors.amber),
                const SizedBox(height: 24),
                const Text('Level Complete!', style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Text('Score: $score', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Moving to Level ${level + 1}...', style: const TextStyle(fontSize: 24, color: Colors.grey)),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade900,
      appBar: AppBar(
        backgroundColor: Colors.red.shade700,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Level $level'),
            Text('Score: $score'),
            Text('Shots: $shotsRemaining'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _togglePause,
            icon: Icon(isPaused ? Icons.play_arrow : Icons.pause),
            tooltip: isPaused ? 'Resume' : 'Pause',
          ),
        ],
      ),
      body: Stack(
        children: [
          // Forge2D Game Widget
          GameWidget(game: game),
          // Pause overlay
          if (isPaused)
            Container(
              color: Colors.black54,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.pause_circle, size: 100, color: Colors.white),
                    const SizedBox(height: 16),
                    const Text(
                      'PAUSED',
                      style: TextStyle(fontSize: 48, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _togglePause,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 20),
                        backgroundColor: Colors.green,
                      ),
                      child: const Text('RESUME', style: TextStyle(fontSize: 24)),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: _quit,
                      child: const Text('QUIT TO MENU', style: TextStyle(color: Colors.white, fontSize: 18)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
