import 'package:life_game/core/enums/project_type_enum.dart';


class ProjectModel {
  const ProjectModel({
    required this.id,
    required this.name,
    required this.typeKey,
    required this.description,
    required this.initialBudgetCents,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String typeKey;
  final String description;
  final int initialBudgetCents;
  final int createdAt;

  ProjectModel copyWith({
    String? name,
    String? typeKey,
    String? description,
    int? initialBudgetCents,
  }) {
    return ProjectModel(
      id: id,
      name: name ?? this.name,
      typeKey: typeKey ?? this.typeKey,
      description: description ?? this.description,
      initialBudgetCents: initialBudgetCents ?? this.initialBudgetCents,
      createdAt: createdAt,
    );
  }

  ProjectTypeEnum? get typeOrNull {
    for (final value in ProjectTypeEnum.values) {
      if (value.name == typeKey) return value;
    }
    return null;
  }

  ProjectTypeEnum get type =>
      typeOrNull ??
      (throw FormatException('Unknown persisted project type: $typeKey'));
}
