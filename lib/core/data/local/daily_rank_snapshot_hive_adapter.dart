import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/models/daily_rank_snapshot_model.dart';

class DailyRankSnapshotModelAdapter
    extends TypeAdapter<DailyRankSnapshotModel> {
  @override
  final int typeId = HiveTypeIds.dailyRankSnapshot;

  @override
  DailyRankSnapshotModel read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < fieldCount; i++) reader.readByte(): reader.read(),
    };
    return DailyRankSnapshotModel(
      dayKey: fields[0] as String,
      epicMinSalesCents: fields[1] as int,
      legendaryMinHeartSkillXp: fields[2] as int,
      recordedAt: fields[3] as int,
      rulesVersion:
          (fields[4] as int?) ?? DailyRankSnapshotModel.currentRulesVersion,
    );
  }

  @override
  void write(BinaryWriter writer, DailyRankSnapshotModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.dayKey)
      ..writeByte(1)
      ..write(obj.epicMinSalesCents)
      ..writeByte(2)
      ..write(obj.legendaryMinHeartSkillXp)
      ..writeByte(3)
      ..write(obj.recordedAt)
      ..writeByte(4)
      ..write(obj.rulesVersion);
  }
}
