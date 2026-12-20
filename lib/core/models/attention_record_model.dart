import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';

part 'attention_record_model.g.dart';

@HiveType(typeId: HiveTypeIds.attentionRecord)
class AttentionRecordModel {
  const AttentionRecordModel({
    required this.id,
    required this.at,
    required this.dayKey,
    required this.eventKey,
    required this.before,
    required this.after,
    required this.delta,
    required this.detail,
    this.durationSeconds,
    this.score,
    this.operationKey,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final int at;

  @HiveField(2)
  final String dayKey;

  @HiveField(3)
  final String eventKey;

  @HiveField(4)
  final double before;

  @HiveField(5)
  final double after;

  @HiveField(6)
  final double delta;

  @HiveField(7)
  final String detail;

  @HiveField(8)
  final int? durationSeconds;

  @HiveField(9)
  final int? score;

  @HiveField(10)
  final String? operationKey;

  AttentionEventEnum get event => AttentionEventEnum.values.firstWhere(
    (value) => value.name == eventKey,
    orElse: () => throw StateError('Unknown attention event: $eventKey'),
  );
}
