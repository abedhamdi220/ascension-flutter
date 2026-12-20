// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'attention_record_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class AttentionRecordModelAdapter extends TypeAdapter<AttentionRecordModel> {
  @override
  final typeId = 7;

  @override
  AttentionRecordModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AttentionRecordModel(
      id: fields[0] as String,
      at: (fields[1] as num).toInt(),
      dayKey: fields[2] as String,
      eventKey: fields[3] as String,
      before: (fields[4] as num).toDouble(),
      after: (fields[5] as num).toDouble(),
      delta: (fields[6] as num).toDouble(),
      detail: fields[7] as String,
      durationSeconds: (fields[8] as num?)?.toInt(),
      score: (fields[9] as num?)?.toInt(),
      operationKey: fields[10] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, AttentionRecordModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.at)
      ..writeByte(2)
      ..write(obj.dayKey)
      ..writeByte(3)
      ..write(obj.eventKey)
      ..writeByte(4)
      ..write(obj.before)
      ..writeByte(5)
      ..write(obj.after)
      ..writeByte(6)
      ..write(obj.delta)
      ..writeByte(7)
      ..write(obj.detail)
      ..writeByte(8)
      ..write(obj.durationSeconds)
      ..writeByte(9)
      ..write(obj.score)
      ..writeByte(10)
      ..write(obj.operationKey);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttentionRecordModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
