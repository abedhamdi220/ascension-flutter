// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'skill_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SkillModelAdapter extends TypeAdapter<SkillModel> {
  @override
  final typeId = 5;

  @override
  SkillModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SkillModel(
      id: fields[0] as String,
      kindKey: fields[1] as String,
      name: fields[4] as String,
      order: (fields[7] as num).toInt(),
      remainderSeconds: (fields[8] as num).toInt(),
      customActivities: (fields[9] as List).cast<String>(),
      createdAt: (fields[10] as num).toInt(),
      systemKey: fields[2] as String?,
      presetKey: fields[3] as String?,
      characteristicId: fields[5] as String?,
      parentSkillId: fields[6] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, SkillModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.kindKey)
      ..writeByte(2)
      ..write(obj.systemKey)
      ..writeByte(3)
      ..write(obj.presetKey)
      ..writeByte(4)
      ..write(obj.name)
      ..writeByte(5)
      ..write(obj.characteristicId)
      ..writeByte(6)
      ..write(obj.parentSkillId)
      ..writeByte(7)
      ..write(obj.order)
      ..writeByte(8)
      ..write(obj.remainderSeconds)
      ..writeByte(9)
      ..write(obj.customActivities)
      ..writeByte(10)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SkillModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
