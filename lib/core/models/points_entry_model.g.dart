// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'points_entry_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PointsEntryModelAdapter extends TypeAdapter<PointsEntryModel> {
  @override
  final typeId = 2;

  @override
  PointsEntryModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PointsEntryModel(
      dayKey: fields[0] as String,
      at: (fields[1] as num).toInt(),
      sourceKey: fields[2] as String,
      skillXp: (fields[4] as num).toInt(),
      characterXp: (fields[5] as num).toInt(),
      weight: (fields[6] as num).toInt(),
      skillId: fields[3] as String?,
      skillKindKey: fields[7] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, PointsEntryModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.dayKey)
      ..writeByte(1)
      ..write(obj.at)
      ..writeByte(2)
      ..write(obj.sourceKey)
      ..writeByte(3)
      ..write(obj.skillId)
      ..writeByte(4)
      ..write(obj.skillXp)
      ..writeByte(5)
      ..write(obj.characterXp)
      ..writeByte(6)
      ..write(obj.weight)
      ..writeByte(7)
      ..write(obj.skillKindKey);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PointsEntryModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
