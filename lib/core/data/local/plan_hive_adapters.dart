import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/models/achievement_model.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/task_model.dart';

class GoalModelAdapter extends TypeAdapter<GoalModel> {
  @override
  final int typeId = HiveTypeIds.goal;

  @override
  GoalModel read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < fieldCount; i++) reader.readByte(): reader.read(),
    };
    return GoalModel(
      id: fields[0] as String,
      name: fields[1] as String,
      description: fields[2] as String,
      startDay: fields[3] as String,
      endDay: fields[4] as String,
      category: fields[5] as String,
      priorityKey: fields[6] as String,
      createdAt: (fields[7] as num).toInt(),
      completedAt: (fields[8] as num?)?.toInt(),
    );
  }

  @override
  void write(BinaryWriter writer, GoalModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.startDay)
      ..writeByte(4)
      ..write(obj.endDay)
      ..writeByte(5)
      ..write(obj.category)
      ..writeByte(6)
      ..write(obj.priorityKey)
      ..writeByte(7)
      ..write(obj.createdAt)
      ..writeByte(8)
      ..write(obj.completedAt);
  }
}

class TaskModelAdapter extends TypeAdapter<TaskModel> {
  @override
  final int typeId = HiveTypeIds.task;

  @override
  TaskModel read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < fieldCount; i++) reader.readByte(): reader.read(),
    };
    return TaskModel(
      id: fields[0] as String,
      goalId: fields[1] as String,
      title: fields[2] as String,
      dayKey: fields[3] as String,
      done: fields[4] as bool,
      doneAt: (fields[5] as num?)?.toInt(),
      repeatDaily: fields[6] as bool? ?? false,
      seriesId: fields[7] as String?,
      cancelled: fields[8] as bool? ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, TaskModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.goalId)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.dayKey)
      ..writeByte(4)
      ..write(obj.done)
      ..writeByte(5)
      ..write(obj.doneAt)
      ..writeByte(6)
      ..write(obj.repeatDaily)
      ..writeByte(7)
      ..write(obj.seriesId)
      ..writeByte(8)
      ..write(obj.cancelled);
  }
}


class AchievementModelAdapter extends TypeAdapter<AchievementModel> {
  @override
  final int typeId = HiveTypeIds.achievement;

  @override
  AchievementModel read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < fieldCount; i++) reader.readByte(): reader.read(),
    };
    return AchievementModel(
      key: fields[0] as String,
      unlockedAt: (fields[1] as num).toInt(),
    );
  }

  @override
  void write(BinaryWriter writer, AchievementModel obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.key)
      ..writeByte(1)
      ..write(obj.unlockedAt);
  }
}
