import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/check_architecture.dart' as architecture;

void main() {
  test('lib follows the shared architecture rules', () {
    expect(architecture.check(Directory('lib')), isEmpty);
  });

  test('architecture guard rejects localization directories and ARB files', () {
    final temp = Directory.systemTemp.createTempSync('ascension_architecture_');
    try {
      final lib = Directory('${temp.path}/lib')..createSync();
      final l10n = Directory('${lib.path}/l10n')..createSync();
      File('${l10n.path}/messages.arb').writeAsStringSync('{}');

      final violations = architecture.check(lib);
      expect(violations, isNotEmpty);
      expect(violations.join('\n'), contains('localization'));
    } finally {
      temp.deleteSync(recursive: true);
    }
  });

  test('architecture guard rejects Flutter localization generation config', () {
    final temp = Directory.systemTemp.createTempSync('ascension_architecture_');
    try {
      final lib = Directory('${temp.path}/lib')..createSync();
      File('${temp.path}/l10n.yaml').writeAsStringSync('arb-dir: lib/l10n');
      File('${temp.path}/pubspec.yaml').writeAsStringSync(
        'dependencies:\n  flutter_localizations:\n    sdk: flutter\n',
      );

      final violations = architecture.check(lib);
      expect(violations, isNotEmpty);
      expect(violations.join('\n'), contains('l10n.yaml'));
      expect(violations.join('\n'), contains('flutter_localizations'));
    } finally {
      temp.deleteSync(recursive: true);
    }
  });

  test(
    'architecture guard rejects references to retired localization APIs',
    () {
      final temp = Directory.systemTemp.createTempSync(
        'ascension_architecture_',
      );
      try {
        final lib = Directory('${temp.path}/lib')..createSync();
        final feature = Directory('${lib.path}/features')..createSync();
        File('${feature.path}/sample.dart').writeAsStringSync(
          'class Sample { Object? get strings => AppLocalizations; }',
        );

        final violations = architecture.check(lib);
        expect(violations, isNotEmpty);
        expect(violations.join('\n'), contains('retired localization layer'));
      } finally {
        temp.deleteSync(recursive: true);
      }
    },
  );

  test('architecture guard allows literals only in feature palette files', () {
    final temp = Directory.systemTemp.createTempSync('ascension_architecture_');
    try {
      final lib = Directory('${temp.path}/lib')..createSync();
      final featureTheme = Directory(
        '${lib.path}/features/profession/presentation/theme',
      )..createSync(recursive: true);
      File('${featureTheme.path}/profession_palette.dart')
          .writeAsStringSync("const accent = Color(0xFFC9A56B);");

      expect(architecture.check(lib), isEmpty);

      final screen = Directory(
        '${lib.path}/features/profession/presentation/screens',
      )..createSync(recursive: true);
      File('${screen.path}/profession_screen.dart')
          .writeAsStringSync("const accent = Color(0xFFC9A56B);");
      expect(
        architecture.check(lib).join('\n'),
        contains('literal Color values'),
      );
    } finally {
      temp.deleteSync(recursive: true);
    }
  });
  test('runtime features do not acquire raw Hive boxes outside bootstrap', () {
    final lib = Directory('lib');
    final violations = <String>[];
    final rawBoxAccess = RegExp(
      r'\b(?:HiveService|Hive)\.box\s*(?:<[^>]+>)?\s*\(',
    );

    for (final entity in lib.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final normalized = entity.path.replaceAll('\\', '/');
      if (normalized == 'lib/app/bootstrap/app_bootstrap.dart' ||
          normalized.startsWith('lib/core/data/repositories/') ||
          normalized.startsWith('lib/core/data/local/')) {
        continue;
      }
      final source = entity.readAsStringSync();
      if (rawBoxAccess.hasMatch(source)) violations.add(normalized);
    }

    expect(
      violations,
      isEmpty,
      reason: 'Use repositories for runtime box access: $violations',
    );
  });
}
