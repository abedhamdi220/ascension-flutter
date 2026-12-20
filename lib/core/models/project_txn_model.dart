import 'package:life_game/core/enums/project_txn_type_enum.dart';


class ProjectTxnModel {
  const ProjectTxnModel({
    required this.id,
    required this.projectId,
    required this.typeKey,
    required this.amountCents,
    required this.at,
    required this.dayKey,
    this.note,
  });

  final String id;
  final String projectId;
  final String typeKey;
  final int amountCents;
  final int at;
  final String dayKey;
  final String? note;

  ProjectTxnTypeEnum? get typeOrNull {
    for (final value in ProjectTxnTypeEnum.values) {
      if (value.name == typeKey) return value;
    }
    return null;
  }

  ProjectTxnTypeEnum get type =>
      typeOrNull ??
      (throw FormatException('Unknown persisted transaction type: $typeKey'));
}
