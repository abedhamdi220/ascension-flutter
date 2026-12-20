import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/domain/inventory_catalog.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';

void main() {
  group('AppAssets manifest', () {
    test('navigation SVGs exactly match the five V11.4 destination glyphs', () {
      expect(AppAssets.navigationIcons, hasLength(5));
      expect(AppAssets.navigationIcons.toSet(), hasLength(5));
      expect(
        AppAssets.navigationIcons,
        equals([
          AppAssets.navHome,
          AppAssets.navFoundation,
          AppAssets.navProfession,
          AppAssets.navBusiness,
          AppAssets.navPlan,
        ]),
        reason: 'The navigation asset order must match MainShell destinations.',
      );

      // Geometry is copied from the inline SVG iconMarkup used by the V11.4
      // HTML reference. Check every segment rather than a short identifying
      // substring so a future asset change cannot silently alter its glyph.
      final expectedShapes = <String, List<String>>{
        AppAssets.navHome: [
          'd="M4 11l8-7 8 7v9H4z"',
        ],
        AppAssets.navFoundation: [
          'd="M9 4a3 3 0 00-5 2 3 3 0 00-1 5 3 3 0 001 5 3 3 0 005 2',
          'M15 4a3 3 0 015 2 3 3 0 011 5 3 3 0 01-1 5 3 3 0 01-5 2M9 4v16M15 4v16M9 9H6M15 9h3M9 15H6M15 15h3"',
        ],
        AppAssets.navProfession: [
          'cx="12" cy="12" r="9"',
          'd="M16.2 7.8l-2.6 5.8-5.8 2.6 2.6-5.8 5.8-2.6z"',
        ],
        AppAssets.navBusiness: [
          'x="3" y="7" width="18" height="14" rx="2"',
          'd="M8 7V5a2 2 0 012-2h4a2 2 0 012 2v2M3 12h18M10 12v2h4v-2"',
        ],
        AppAssets.navPlan: [
          'cx="12" cy="12" r="9"',
          'cx="12" cy="12" r="5"',
          'cx="12" cy="12" r="1"',
        ],
      };

      for (final entry in expectedShapes.entries) {
        expect(
          AppAssets.allBundledSvg,
          contains(entry.key),
          reason: 'Navigation SVG must be part of the asset manifest.',
        );
        final svg = File(entry.key).readAsStringSync();
        expect(svg, contains('viewBox="0 0 24 24"'));
        expect(svg, contains('stroke-width="1.7"'));
        expect(svg, contains('stroke-linecap="round"'));
        expect(svg, contains('stroke-linejoin="round"'));
        for (final geometry in entry.value) {
          expect(svg, contains(geometry), reason: entry.key);
        }
      }
    });

    test('every registered SVG, PNG, cover, piece, and font exists', () {
      final assets = <String>{
        ...AppAssets.allBundledSvg,
        ...AppAssets.allBundledPng,
        ...AppAssets.allBundledCovers,
        ...AppAssets.allBundledArtwork,
        ...AppAssets.allBundledPieces,
        ...AppAssets.allBundledFonts,
      };

      for (final asset in assets) {
        expect(
          File(asset).existsSync(),
          isTrue,
          reason: 'Missing bundled asset: $asset',
        );
      }
    });

    test('inventory skin medallions are bundled as SVG previews', () {
      final previews = [
        AppAssets.inventorySkinClassicGold,
        AppAssets.inventorySkinPlatinum,
        AppAssets.inventorySkinEbony,
        AppAssets.inventorySkinRoyal,
      ];

      expect(AppAssets.allBundledSvg, containsAll(previews));
      for (final preview in previews) {
        expect(
          File(preview).existsSync(),
          isTrue,
          reason: 'Missing inventory skin preview: $preview',
        );
      }
    });

    test('every chess piece resolves to a bundled image', () {
      for (final piece in ChessPieceEnum.values) {
        expect(
          File(AppAssets.chessPiece(piece)).existsSync(),
          isTrue,
          reason: 'Missing chess piece asset for ${piece.name}',
        );
      }
    });

    test('skin artwork readiness matches the complete bundled piece sets', () {
      expect(InventoryCatalog.defaultSkinKey, AppAssets.defaultChessPieceSkin);
      for (final skin in InventoryCatalog.skins) {
        expect(
          AppAssets.hasChessPieceSkin(skin.key),
          skin.artworkReady,
          reason:
              'Skin ${skin.key} must only be enabled when all piece assets exist.',
        );
      }

      for (final piece in ChessPieceEnum.values) {
        expect(
          File(
            AppAssets.chessPiece(
              piece,
              skinKey: InventoryCatalog.defaultSkinKey,
            ),
          ).existsSync(),
          isTrue,
        );
      }
      expect(
        () => AppAssets.chessPiece(ChessPieceEnum.king, skinKey: 'platinum'),
        throwsArgumentError,
      );
    });

    test('Plan and Business artwork is registered in the manifest', () {
      expect(AppAssets.allBundledArtwork, contains(AppAssets.artworkBusiness));
      expect(AppAssets.allBundledArtwork, contains(AppAssets.artworkSummit));
      expect(File(AppAssets.artworkBusiness).existsSync(), isTrue);
      expect(File(AppAssets.artworkSummit).existsSync(), isTrue);
      expect(AppAssets.coverSourceWidths[AppAssets.artworkBusiness], 640);
      expect(AppAssets.coverSourceHeights[AppAssets.artworkBusiness], 640);
      expect(AppAssets.coverSourceWidths[AppAssets.artworkSummit], 640);
      expect(AppAssets.coverSourceHeights[AppAssets.artworkSummit], 640);
    });

    test('Home cover metadata matches the delivered crop', () {
      expect(AppAssets.coverSourceWidths[AppAssets.coverHome], 480);
      expect(AppAssets.coverSourceHeights[AppAssets.coverHome], 800);
    });
  });
}
