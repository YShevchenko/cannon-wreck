import 'package:flutter_test/flutter_test.dart';
import 'package:cannon_wreck_app/main.dart';

void main() {
  group('Achievement', () {
    test('creates achievement with correct properties', () {
      final achievement = Achievement(
        id: 'test',
        title: 'Test Title',
        description: 'Test Description',
        targetScore: 250,
      );

      expect(achievement.id, 'test');
      expect(achievement.title, 'Test Title');
      expect(achievement.description, 'Test Description');
      expect(achievement.targetScore, 250);
    });

    test('achievements list contains expected achievements', () {
      expect(achievements.length, 4);
      expect(achievements[0].id, 'score_100');
      expect(achievements[1].id, 'score_500');
      expect(achievements[2].id, 'score_1000');
      expect(achievements[3].id, 'score_2000');
    });

    test('achievement targets are in ascending order', () {
      for (int i = 0; i < achievements.length - 1; i++) {
        expect(
          achievements[i].targetScore < achievements[i + 1].targetScore,
          true,
          reason: 'Achievement targets should be in ascending order',
        );
      }
    });

    test('achievement ids are unique', () {
      final ids = achievements.map((a) => a.id).toSet();
      expect(ids.length, achievements.length);
    });

    test('all achievements have valid targets', () {
      for (var achievement in achievements) {
        expect(achievement.targetScore, greaterThan(0));
      }
    });

    test('achievement titles are descriptive', () {
      expect(achievements[0].title, 'Sharpshooter');
      expect(achievements[1].title, 'Demolition Expert');
      expect(achievements[2].title, 'Wrecking Machine');
      expect(achievements[3].title, 'Master Destroyer');
    });
  });
}
