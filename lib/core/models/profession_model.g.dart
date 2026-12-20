// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profession_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ProfessionModelAdapter extends TypeAdapter<ProfessionModel> {
  @override
  final typeId = 3;

  @override
  ProfessionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ProfessionModel(
      id: fields[0] as String,
      name: fields[2] as String,
      createdAt: (fields[3] as num).toInt(),
      presetKey: fields[1] as String?,
      presetTreeInitialized: fields[4] == null ? false : fields[4] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, ProfessionModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.presetKey)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.createdAt)
      ..writeByte(4)
      ..write(obj.presetTreeInitialized);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProfessionModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
