
enum ProjectTypeEnum {
  commercial,
  personalSkill;

  String get label => switch (this) {
    ProjectTypeEnum.commercial => 'Commercial',
    ProjectTypeEnum.personalSkill => 'Personal Skill',
  };
}
