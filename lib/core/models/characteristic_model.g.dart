// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'characteristic_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CharacteristicModelAdapter extends TypeAdapter<CharacteristicModel> {
  @override
  final typeId = 4;

  @override
  CharacteristicModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CharacteristicModel(
      id: fields[0] as String,
      professionId: fields[1] as String,
      name: fields[3] as String,
      order: (fields[4] as num).toInt(),
      presetKey: fields[2] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, CharacteristicModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.professionId)
      ..writeByte(2)
      ..write(obj.presetKey)
      ..writeByte(3)
      ..write(obj.name)
      ..writeByte(4)
      ..write(obj.order);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CharacteristicModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
