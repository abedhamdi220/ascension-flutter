import 'dart:io';

/// Lightweight source-architecture guard used by `test/architecture_test.dart`.
///
/// Keep these rules aligned with the project's boundaries:
/// - Screens/widgets must not access Hive or repositories directly.
/// - Wall-clock access belongs only in `core/clock.dart`.
/// - Literal palette colors belong in Core theme files or feature-owned
///   presentation/theme files.
/// - Hive initialization/adapter registration belongs only in HiveService.
/// - The product UI is English-only; generated localization artifacts and APIs
///   are not part of this application.
/// - App roots remain LTR; RTL is allowed only inside attention-scale visuals.
List<String> check(Directory library) {
  if (!library.existsSync()) {
    return <String>['Library directory does not exist: ${library.path}'];
  }

  final violations = <String>[];
  final root = library.absolute.path.replaceAll('\\', '/');
  final projectRoot = library.absolute.parent;
  final localizationConfig = File('${projectRoot.path}/l10n.yaml');
  if (localizationConfig.existsSync()) {
    violations.add('l10n.yaml: Flutter localization generation is retired.');
  }

  final pubspecFile = File('${projectRoot.path}/pubspec.yaml');
  if (pubspecFile.existsSync()) {
    final pubspec = pubspecFile.readAsStringSync();
    if (RegExp(
      r'^\s{2}flutter_localizations\s*:',
      multiLine: true,
    ).hasMatch(pubspec)) {
      violations.add(
        'pubspec.yaml: remove the direct flutter_localizations dependency.',
      );
    }
    if (RegExp(
      r'^\s{2}generate:\s*true(?:\s+#.*)?$',
      multiLine: true,
    ).hasMatch(pubspec)) {
      violations.add(
        'pubspec.yaml: Flutter localization generation must remain disabled.',
      );
    }
  }

  const rtlVisualizationFiles = <String>{
    'core/widgets/attention_bar.dart',
    'features/focus/presentation/screens/spend_session_screen.dart',
    'features/focus/presentation/widgets/spend_session_widgets.dart',
  };

  for (final entity in library.listSync(recursive: true, followLinks: false)) {
    final normalizedPath = entity.absolute.path.replaceAll('\\', '/');
    final relativePath = normalizedPath.startsWith('$root/')
        ? normalizedPath.substring(root.length + 1)
        : normalizedPath;
    final pathSegments = relativePath.split('/');

    if (entity is Directory) {
      if (pathSegments.contains('l10n')) {
        violations.add(
          '$relativePath: localization directories are retired; keep the app English-only.',
        );
      }
      continue;
    }

    if (entity is! File) continue;

    if (entity.path.toLowerCase().endsWith('.arb')) {
      violations.add(
        '$relativePath: ARB localization files are not allowed in the English-only app.',
      );
      continue;
    }

    if (!entity.path.endsWith('.dart')) continue;

    final source = entity.readAsStringSync();

    final hasActiveArabicCopy = source.split('\n').any((line) {
      final trimmed = line.trimLeft();
      if (trimmed.startsWith('//') ||
          trimmed.startsWith('/*') ||
          trimmed.startsWith('*')) {
        return false;
      }
      return RegExp(r'[\u0600-\u06FF]').hasMatch(line);
    });
    if (hasActiveArabicCopy) {
      violations.add(
        '$relativePath: runtime UI/source must not contain Arabic copy; use English product text.',
      );
    }

    if (RegExp(r'TextDirection\.rtl').hasMatch(source) &&
        !rtlVisualizationFiles.contains(relativePath)) {
      violations.add(
        '$relativePath: RTL is reserved for the approved attention-scale visualizations.',
      );
    }

    if (relativePath == 'main.dart' ||
        relativePath == 'app/life_game_app.dart') {
      final hasEnglishLocale = RegExp(
        r"""locale:\s*const\s+Locale\(\s*['"]en['"]\s*\)""",
      ).hasMatch(source);
      final hasEnglishOnlySupportedLocales = RegExp(
        r"""supportedLocales:\s*const\s*\[\s*Locale\(\s*['"]en['"]\s*\)\s*\]""",
      ).hasMatch(source);
      if (!hasEnglishLocale || !hasEnglishOnlySupportedLocales) {
        violations.add(
          '$relativePath: app entry points must explicitly configure English-only locale support.',
        );
      }
    }

    final hasRetiredLocalizationApi = RegExp(
      r'\b(?:AppLocalizations|StageThreeL10n)\b|(?:package:life_game/)?l10n/',
    ).hasMatch(source);
    if (hasRetiredLocalizationApi) {
      violations.add(
        '$relativePath: references the retired localization layer; use the English AppStrings API or plain English copy.',
      );
    }

    final isUiFile =
        relativePath.startsWith('features/') &&
        (relativePath.contains('/presentation/screens/') ||
            relativePath.contains('/presentation/widgets/'));
    if (isUiFile &&
        (source.contains("import 'package:life_game/core/data/repositories/") ||
            source.contains("import 'package:hive_ce/") ||
            source.contains("import 'package:hive_ce';"))) {
      violations.add(
        '$relativePath: UI code must use its Controller, not Hive/Repository directly.',
      );
    }

    if (relativePath != 'clock.dart' &&
        relativePath != 'core/clock.dart' &&
        RegExp(r'\bDateTime\.now\s*\(\s*\)').hasMatch(source)) {
      violations.add(
        '$relativePath: use the injected Clock instead of DateTime.now().',
      );
    }

    final isPaletteFile =
        relativePath == 'core/theme/app_colors.dart' ||
        (relativePath.startsWith('features/') &&
            relativePath.contains('/presentation/theme/'));
    if (!isPaletteFile &&
        RegExp(r'\bColor\s*\(\s*0x[0-9a-fA-F]+').hasMatch(source)) {
      violations.add(
        '$relativePath: literal Color values must be defined in a Core or feature palette file.',
      );
    }

    final isHiveService =
        relativePath == 'data/local/hive_service.dart' ||
        relativePath == 'core/data/local/hive_service.dart';
    if (!isHiveService &&
        (RegExp(r'\bHive\.initFlutter\s*\(').hasMatch(source) ||
            RegExp(r'\bHive\.registerAdapter\s*\(').hasMatch(source))) {
      violations.add(
        '$relativePath: Hive initialization and adapter registration belong in HiveService.',
      );
    }
  }

  violations.sort();
  return violations;
}
