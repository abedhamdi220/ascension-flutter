import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';


abstract final class CharacterCurve {
  static int levelFor(int totalCharacterXp) {
    final xp = totalCharacterXp < 0 ? 0 : totalCharacterXp;
    for (var level = 1; level < EconomyConfig.maxCharacterLevel; level++) {
      final nextLevelXp = level * EconomyConfig.xpPerCharacterLevel;
      if (xp < nextLevelXp) return level;
    }
    return EconomyConfig.maxCharacterLevel;
  }

  static int pointsInLevel(int totalCharacterXp) {
    final xp = totalCharacterXp < 0 ? 0 : totalCharacterXp;
    if (xp >= EconomyConfig.maxCharacterXp) {
      return EconomyConfig.xpPerCharacterLevel;
    }
    return xp % EconomyConfig.xpPerCharacterLevel;
  }

  static double levelProgress(int totalCharacterXp) =>
      pointsInLevel(totalCharacterXp) / EconomyConfig.xpPerCharacterLevel;

  static ChessPieceEnum pieceFor(int level) {
    final safeLevel = level.clamp(1, EconomyConfig.maxCharacterLevel).toInt();
    final index = (safeLevel - 1) ~/ EconomyConfig.levelsPerCharacterPiece;
    return ChessPieceEnum.values[index];
  }

  static double bandFill(int totalCharacterXp) {
    final xp = totalCharacterXp < 0 ? 0 : totalCharacterXp;
    if (xp >= EconomyConfig.maxCharacterXp) return 1;
    final level = levelFor(xp);
    final pieceIndex = (level - 1) ~/ EconomyConfig.levelsPerCharacterPiece;
    final pieceStartXp =
        pieceIndex *
        EconomyConfig.levelsPerCharacterPiece *
        EconomyConfig.xpPerCharacterLevel;
    final xpWithinPiece = xp - pieceStartXp;
    const pieceCost =
        EconomyConfig.levelsPerCharacterPiece *
        EconomyConfig.xpPerCharacterLevel;
    return (xpWithinPiece / pieceCost).clamp(0.0, 1.0).toDouble();
  }

  static String titleKeyForLevel(int level) => switch (pieceFor(level)) {
    ChessPieceEnum.pawn => 'apprentice',
    ChessPieceEnum.knight => 'rising_knight',
    ChessPieceEnum.bishop => 'strategist',
    ChessPieceEnum.rook => 'fortress',
    ChessPieceEnum.queen => 'sovereign',
    ChessPieceEnum.king => 'grandmaster',
  };
}
