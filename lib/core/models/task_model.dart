import 'package:life_game/core/constants/constants.dart';

class TaskModel {
  const TaskModel({
    required this.id,
    required this.goalId,
    required this.title,
    required this.dayKey,
    required this.done,
    required this.repeatDaily,
    this.doneAt,
    this.seriesId,
    this.cancelled = false,
  });

  final String id;
  final String goalId;
  final String title;

  final String dayKey;
  final bool done;

  final int? doneAt;
  final bool repeatDaily;

  final String? seriesId;

  final bool cancelled;

  TaskModel copyWith({
    String? title,
    String? dayKey,
    bool? done,
    int? doneAt,
    bool clearDoneAt = false,
    String? seriesId,
    bool clearSeriesId = false,
    bool? cancelled,
  }) => TaskModel(
    id: id,
    goalId: goalId,
    title: title ?? this.title,
    dayKey: dayKey ?? this.dayKey,
    done: done ?? this.done,
    doneAt: clearDoneAt ? null : (doneAt ?? this.doneAt),
    repeatDaily: repeatDaily,
    seriesId: clearSeriesId ? null : (seriesId ?? this.seriesId),
    cancelled: cancelled ?? this.cancelled,
  );

  static const int hiveTypeId = HiveTypeIds.task;
}
