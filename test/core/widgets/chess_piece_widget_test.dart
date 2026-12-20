import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/widgets/chess_piece_widget.dart';

void main() {
  testWidgets('ChessPieceWidget resolves all pieces using the selected skin',
      (tester) async {
    for (final piece in ChessPieceEnum.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChessPieceWidget(
              piece: piece,
              bandFill: 1,
              // This test verifies asset selection, not responsive sizing.
              // Supplying a fixed size avoids coupling it to ScreenUtilInit.
              size: 100,
              skinKey: AppAssets.defaultChessPieceSkin,
              semanticLabel: piece.name,
            ),
          ),
        ),
      );

      final images = tester.widgetList<Image>(find.byType(Image));
      expect(images, isNotEmpty);
      for (final image in images) {
        // Image.asset may wrap AssetImage in ResizeImage when cache dimensions
        // are provided. Verify the underlying asset rather than the wrapper.
        final imageProvider = image.image;
        final assetImage = imageProvider is ResizeImage
            ? imageProvider.imageProvider
            : imageProvider;
        expect(assetImage, isA<AssetImage>());
        expect(
          (assetImage as AssetImage).assetName,
          AppAssets.chessPiece(
            piece,
            skinKey: AppAssets.defaultChessPieceSkin,
          ),
        );
      }
    }
  });
}
