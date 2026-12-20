import 'dart:io';

/// Lightweight source-architecture guard used by `test/architecture_test.dart`.
///
/// Keep these rules aligned with the project's boundaries:
/// - Screens/widgets must not access Hive or repositories directly.
/// - Wall-clock access belongs only in `core/clock.dart`.
/// - Literal palette colors belong only in `core/theme/app_colors.dart`.
/// - Hive initialization/adapter registration belongs only in HiveService.
/// - Runtime copy is English-only; generated legacy localization files are inert.
/// - App roots remain LTR; RTL is allowed only inside attention-scale visuals.
List<String> check(Directory library) {
  if (!library.existsSync()) {
    return <String>['Library directory does not exist: ${library.path}'];
  }

  final violations = <String>[];
  final root = library.absolute.path.replaceAll('\\', '/');
  const rtlVisualizationFiles = <String>{
    'core/widgets/attention_bar.dart',
    'features/focus/presentation/screens/spend_session_screen.dart',
  };

  for (final entity in library.listSync(recursive: true, followLinks: false)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;

    final normalizedPath = entity.absolute.path.replaceAll('\\', '/');
    final relativePath = normalizedPath.startsWith('$root/')
        ? normalizedPath.substring(root.length + 1)
        : normalizedPath;
    final source = entity.readAsStringSync();

    // Generated localization artifacts are retained for now, but the runtime
    // app is English-only and must not depend on their locale-specific APIs.
    final isLegacyLocalizationFile = relativePath.startsWith('l10n/');
    if (!isLegacyLocalizationFile) {
      final hasActiveArabicCopy = source.split('\n').any((line) {
        final trimmed = line.trimLeft();
        if (trimmed.startsWith('//') || trimmed.startsWith('/*') ||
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
    }

    if (RegExp(r'TextDirection\.rtl').hasMatch(source) &&
        !rtlVisualizationFiles.contains(relativePath)) {
      violations.add(
        '$relativePath: RTL is reserved for the approved attention-scale visualizations.',
      );
    }

    if (relativePath == 'main.dart' || relativePath == 'app/life_game_app.dart') {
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

    if (!isLegacyLocalizationFile &&
        RegExp(r"""import\s+['"](?:package:life_game/)?l10n/""").hasMatch(source)) {
      violations.add(
        '$relativePath: active app code must not import the retired localization layer.',
      );
    }

    final isUiFile = relativePath.startsWith('features/') &&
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

    if (relativePath != 'theme/app_colors.dart' &&
        relativePath != 'core/theme/app_colors.dart' &&
        RegExp(r'\bColor\s*\(\s*0x[0-9a-fA-F]+').hasMatch(source)) {
      violations.add(
        '$relativePath: literal Color values must be defined in AppColors.',
      );
    }

    final isHiveService = relativePath == 'data/local/hive_service.dart' ||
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
