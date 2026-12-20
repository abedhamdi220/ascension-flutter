// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spend_item_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SpendItemModelAdapter extends TypeAdapter<SpendItemModel> {
  @override
  final typeId = 6;

  @override
  SpendItemModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SpendItemModel(
      id: fields[0] as String,
      name: fields[2] as String,
      lossPer10Min: (fields[3] as num).toInt(),
      archived: fields[4] as bool,
      order: (fields[5] as num).toInt(),
      presetKey: fields[1] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, SpendItemModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.presetKey)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.lossPer10Min)
      ..writeByte(4)
      ..write(obj.archived)
      ..writeByte(5)
      ..write(obj.order);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SpendItemModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
