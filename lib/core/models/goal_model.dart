import 'package:life_game/core/constants/constants.dart';

class GoalModel {
  const GoalModel({
    required this.id,
    required this.name,
    required this.description,
    required this.startDay,
    required this.endDay,
    required this.category,
    required this.priorityKey,
    required this.createdAt,
    this.completedAt,
  });

  final String id;
  final String name;
  final String description;
  final String startDay;
  final String endDay;

  final String category;

  final String priorityKey;

  final int createdAt;

  final int? completedAt;

  bool get isCompleted => completedAt != null;

  GoalModel copyWith({
    String? name,
    String? description,
    String? startDay,
    String? endDay,
    String? category,
    String? priorityKey,
    int? completedAt,
  }) => GoalModel(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    startDay: startDay ?? this.startDay,
    endDay: endDay ?? this.endDay,
    category: category ?? this.category,
    priorityKey: priorityKey ?? this.priorityKey,
    createdAt: createdAt,
    completedAt: completedAt ?? this.completedAt,
  );

  static const int hiveTypeId = HiveTypeIds.goal;
}
