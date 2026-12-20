
class FoundationActivityPreset {
  const FoundationActivityPreset({required this.presetKey});

  final String presetKey;
}

class FoundationSkillPreset {
  const FoundationSkillPreset({
    required this.systemKey,
    required this.nameKey,
    required this.defaultName,
    required this.activities,
  });

  final String systemKey;
  final String nameKey;
  final String defaultName;
  final List<FoundationActivityPreset> activities;
}

abstract final class FoundationSkills {
  static const List<FoundationSkillPreset> all = [
    FoundationSkillPreset(
      systemKey: 'muscles',
      nameKey: 'muscles',
      defaultName: 'Muscles',
      activities: [
        FoundationActivityPreset(presetKey: 'push_ups'),
        FoundationActivityPreset(presetKey: 'weightlifting'),
        FoundationActivityPreset(presetKey: 'pull_ups'),
        FoundationActivityPreset(presetKey: 'squats'),
        FoundationActivityPreset(presetKey: 'plank'),
      ],
    ),
    FoundationSkillPreset(
      systemKey: 'tendons',
      nameKey: 'tendons',
      defaultName: 'Tendons',
      activities: [
        FoundationActivityPreset(presetKey: 'joint_mobility'),
        FoundationActivityPreset(presetKey: 'eccentric_training'),
        FoundationActivityPreset(presetKey: 'resistance_bands'),
        FoundationActivityPreset(presetKey: 'isometric_holds'),
      ],
    ),
    FoundationSkillPreset(
      systemKey: 'heart',
      nameKey: 'heart',
      defaultName: 'Heart',
      activities: [
        FoundationActivityPreset(presetKey: 'brisk_walking'),
        FoundationActivityPreset(presetKey: 'cycling'),
        FoundationActivityPreset(presetKey: 'slow_jogging'),
        FoundationActivityPreset(presetKey: 'swimming'),
      ],
    ),
    FoundationSkillPreset(
      systemKey: 'cardio',
      nameKey: 'cardio',
      defaultName: 'Cardio',
      activities: [
        FoundationActivityPreset(presetKey: 'running'),
        FoundationActivityPreset(presetKey: 'jump_rope'),
        FoundationActivityPreset(presetKey: 'hiit'),
        FoundationActivityPreset(presetKey: 'rowing'),
      ],
    ),
    FoundationSkillPreset(
      systemKey: 'flexibility',
      nameKey: 'flexibility',
      defaultName: 'Flexibility',
      activities: [
        FoundationActivityPreset(presetKey: 'static_stretching'),
        FoundationActivityPreset(presetKey: 'dynamic_stretching'),
        FoundationActivityPreset(presetKey: 'yoga'),
        FoundationActivityPreset(presetKey: 'mobility_flow'),
      ],
    ),
  ];
}


abstract final class SkillActivityKey {
  static String foundation(String systemKey, String activityPresetKey) =>
      'foundation:$systemKey|$activityPresetKey';

  static String custom(String skillId, String activityName) =>
      'skill:$skillId|${Uri.encodeComponent(activityName.trim().toLowerCase())}';
}
