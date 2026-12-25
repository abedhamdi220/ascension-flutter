import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/constants/foundation_skills.dart';

void main() {
  test('Foundation seed catalog defines the five fixed roots exactly once', () {
    expect(FoundationSkills.all, hasLength(5));
    expect(
      FoundationSkills.all.map((item) => item.systemKey).toSet(),
      hasLength(5),
    );
    expect(
      FoundationSkills.all.map((item) => item.systemKey),
      containsAll(['muscles', 'tendons', 'heart', 'cardio', 'flexibility']),
    );

    for (final root in FoundationSkills.all) {
      expect(root.activities, isNotEmpty);
      expect(
        root.activities.map((item) => item.presetKey).toSet(),
        hasLength(root.activities.length),
      );
    }
  });
}
