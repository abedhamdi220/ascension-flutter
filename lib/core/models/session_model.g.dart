// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SessionModelAdapter extends TypeAdapter<SessionModel> {
  @override
  final typeId = 14;

  @override
  SessionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SessionModel(
      id: fields[0] as String,
      skillId: fields[1] as String,
      dayKey: fields[9] as String,
      startedAt: (fields[3] as num).toInt(),
      endedAt: (fields[4] as num).toInt(),
      activeSeconds: (fields[5] as num).toInt(),
      weight: (fields[6] as num).toInt(),
      skillXp: (fields[7] as num).toInt(),
      characterXp: (fields[8] as num).toInt(),
      activity: fields[2] as String?,
      skillKindKey: fields[10] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, SessionModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.skillId)
      ..writeByte(2)
      ..write(obj.activity)
      ..writeByte(3)
      ..write(obj.startedAt)
      ..writeByte(4)
      ..write(obj.endedAt)
      ..writeByte(5)
      ..write(obj.activeSeconds)
      ..writeByte(6)
      ..write(obj.weight)
      ..writeByte(7)
      ..write(obj.skillXp)
      ..writeByte(8)
      ..write(obj.characterXp)
      ..writeByte(9)
      ..write(obj.dayKey)
      ..writeByte(10)
      ..write(obj.skillKindKey);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
