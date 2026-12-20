import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';


class ProjectModelAdapter extends TypeAdapter<ProjectModel> {
  @override
  final int typeId = HiveTypeIds.project;

  @override
  ProjectModel read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < fieldCount; i++) reader.readByte(): reader.read(),
    };
    return ProjectModel(
      id: fields[0] as String,
      name: fields[1] as String,
      typeKey: fields[2] as String,
      description: fields[3] as String,
      initialBudgetCents: (fields[4] as num).toInt(),
      createdAt: (fields[5] as num).toInt(),
    );
  }

  @override
  void write(BinaryWriter writer, ProjectModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.typeKey)
      ..writeByte(3)
      ..write(obj.description)
      ..writeByte(4)
      ..write(obj.initialBudgetCents)
      ..writeByte(5)
      ..write(obj.createdAt);
  }
}


class ProjectTxnModelAdapter extends TypeAdapter<ProjectTxnModel> {
  @override
  final int typeId = HiveTypeIds.projectTxn;

  @override
  ProjectTxnModel read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < fieldCount; i++) reader.readByte(): reader.read(),
    };
    return ProjectTxnModel(
      id: fields[0] as String,
      projectId: fields[1] as String,
      typeKey: fields[2] as String,
      amountCents: (fields[3] as num).toInt(),
      at: (fields[4] as num).toInt(),
      dayKey: fields[5] as String,
      note: fields[6] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, ProjectTxnModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.projectId)
      ..writeByte(2)
      ..write(obj.typeKey)
      ..writeByte(3)
      ..write(obj.amountCents)
      ..writeByte(4)
      ..write(obj.at)
      ..writeByte(5)
      ..write(obj.dayKey)
      ..writeByte(6)
      ..write(obj.note);
  }
}
