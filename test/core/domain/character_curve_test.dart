import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/character_curve.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';

void main() {
  test('follows level and chess piece boundaries', () {
    expect(CharacterCurve.levelFor(0), 1);
    expect(CharacterCurve.pieceFor(1), ChessPieceEnum.pawn);
    expect(CharacterCurve.levelFor(999), 1);
    expect(CharacterCurve.levelFor(1000), 2);
    expect(CharacterCurve.levelFor(10000), 11);
    expect(CharacterCurve.pieceFor(11), ChessPieceEnum.knight);
    expect(CharacterCurve.levelFor(13620), 14);
    expect(CharacterCurve.pieceFor(60), ChessPieceEnum.king);
    expect(CharacterCurve.titleKeyForLevel(1), 'apprentice');
    expect(CharacterCurve.titleKeyForLevel(11), 'rising_knight');
    expect(CharacterCurve.titleKeyForLevel(51), 'grandmaster');
  });

  test('keeps level progress separate from the chess-piece band fill', () {
    expect(CharacterCurve.levelProgress(999), closeTo(0.999, 1e-9));
    expect(CharacterCurve.bandFill(999), closeTo(0.0999, 1e-9));
    expect(CharacterCurve.bandFill(1000), closeTo(0.1, 1e-9));
    expect(CharacterCurve.bandFill(10000), 0);
    expect(CharacterCurve.levelProgress(13620), closeTo(0.62, 1e-9));
    expect(CharacterCurve.bandFill(13620), closeTo(0.362, 1e-9));
    expect(CharacterCurve.bandFill(59000), closeTo(0.9, 1e-9));
    expect(CharacterCurve.levelProgress(60000), 1);
    expect(CharacterCurve.bandFill(60000), 1);
    expect(CharacterCurve.levelFor(100000), 60);
  });
}
