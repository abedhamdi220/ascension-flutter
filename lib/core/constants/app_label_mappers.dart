import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/constants/foundation_skills.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/skill_model.dart';

/// Shared display-label mappers for core domain enums and keys.
abstract final class AppLabelMappers {
  static String pieceName(AppStrings strings, ChessPieceEnum piece) =>
      switch (piece) {
        ChessPieceEnum.pawn => strings.piecePawn,
        ChessPieceEnum.knight => strings.pieceKnight,
        ChessPieceEnum.bishop => strings.pieceBishop,
        ChessPieceEnum.rook => strings.pieceRook,
        ChessPieceEnum.queen => strings.pieceQueen,
        ChessPieceEnum.king => strings.pieceKing,
      };

  static String titleName(AppStrings strings, String key, {String? fallback}) =>
      switch (key) {
        'apprentice' || 'titleApprentice' => strings.titleApprentice,
        'rising_knight' || 'titleRisingKnight' => strings.titleRisingKnight,
        'strategist' || 'titleStrategist' => strings.titleStrategist,
        'fortress' || 'titleFortress' => strings.titleFortress,
        'sovereign' || 'titleSovereign' => strings.titleSovereign,
        'grandmaster' || 'titleGrandmaster' => strings.titleGrandmaster,
        _ => fallback ?? key,
      };

  static String zoneName(AppStrings strings, AttentionZoneEnum zone) =>
      switch (zone) {
        AttentionZoneEnum.deepFocus => strings.zoneDeepFocus,
        AttentionZoneEnum.sustained => strings.zoneSustained,
        AttentionZoneEnum.fragmented => strings.zoneFragmented,
        AttentionZoneEnum.popcorn => strings.zonePopcorn,
        AttentionZoneEnum.critical => strings.zoneCritical,
      };

  static String dayTierName(AppStrings strings, DayTierEnum tier) =>
      switch (tier) {
        DayTierEnum.blackIron => strings.dailyBlackIron,
        DayTierEnum.bronze => strings.dailyBronze,
        DayTierEnum.silver => strings.dailySilver,
        DayTierEnum.gold => strings.dailyGold,
        DayTierEnum.epic => strings.dailyEpic,
        DayTierEnum.legendary => strings.dailyLegendary,
      };

  static String reportRankName(AppStrings strings, DayTierEnum tier) =>
      switch (tier) {
        DayTierEnum.blackIron => strings.reportRankBlackIron,
        DayTierEnum.bronze => strings.reportRankBronze,
        DayTierEnum.silver => strings.reportRankSilver,
        DayTierEnum.gold => strings.reportRankGold,
        DayTierEnum.epic => strings.reportRankEpic,
        DayTierEnum.legendary => strings.reportRankLegendary,
      };

  static String skillName(
    AppStrings strings,
    SkillModel skill, {
    bool usePresetKey = false,
  }) {
    if (skill.kind == SkillKindEnum.foundation && skill.systemKey != null) {
      for (final preset in FoundationSkills.all) {
        if (preset.systemKey == skill.systemKey) {
          return strings.presetName(preset.nameKey, skill.name);
        }
      }
      // Keep an unknown saved skill readable; never relabel it as the first preset.
      return skill.name;
    }
    return usePresetKey
        ? strings.presetName(skill.presetKey, skill.name)
        : skill.name;
  }
}
