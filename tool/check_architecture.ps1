$ErrorActionPreference = 'Stop'
$projectRoot = (Get-Location).Path
$libRoot = Join-Path $projectRoot 'lib'
if (-not (Test-Path $libRoot)) {
  throw 'Run this script from the Flutter project root.'
}

$problems = [System.Collections.Generic.List[string]]::new()

$localizationConfig = Join-Path $projectRoot 'l10n.yaml'
if (Test-Path $localizationConfig) {
  $problems.Add('l10n.yaml: Flutter localization generation is retired.')
}

$pubspecPath = Join-Path $projectRoot 'pubspec.yaml'
if (Test-Path $pubspecPath) {
  $pubspecText = Get-Content -LiteralPath $pubspecPath -Raw
  if ($pubspecText -match '(?m)^\s{2}flutter_localizations\s*:') {
    $problems.Add('pubspec.yaml: remove the direct flutter_localizations dependency.')
  }
  if ($pubspecText -match '(?m)^\s{2}generate:\s*true(?:\s+#.*)?$') {
    $problems.Add('pubspec.yaml: Flutter localization generation must remain disabled.')
  }
}

$localizationDirectories = Get-ChildItem -Path $libRoot -Recurse -Directory |
  Where-Object { $_.Name -eq 'l10n' }
foreach ($directory in $localizationDirectories) {
  $relative = $directory.FullName.Substring($libRoot.Length + 1).Replace('\', '/')
  $problems.Add("${relative}: localization directories are retired; keep the app English-only.")
}

$arbFiles = Get-ChildItem -Path $libRoot -Recurse -File -Filter '*.arb'
foreach ($file in $arbFiles) {
  $relative = $file.FullName.Substring($libRoot.Length + 1).Replace('\', '/')
  $problems.Add("${relative}: ARB localization files are not allowed in the English-only app.")
}

$rules = @(
  @{ Name = 'Color(0x...) outside palette files'; Pattern = 'Color\(\s*0x'; Allowed = @('core/theme/app_colors.dart', 'presentation/theme/') },
  @{ Name = 'Colors.* outside core/theme'; Pattern = '\bColors\.(?!(?:transparent|black|white)\b)\w+'; Allowed = @('core/theme/') },
  @{ Name = 'DateTime.now() outside Clock'; Pattern = 'DateTime\.now\('; Allowed = @('core/clock.dart') },
  @{ Name = 'Hive initialization outside HiveService'; Pattern = 'Hive\.(init|initFlutter|registerAdapter|registerAdapters|openBox)\b'; Allowed = @('hive_service.dart', 'hive_registrar.g.dart') },
  @{ Name = 'direct ScreenUtil units outside shared size definitions'; Pattern = '\b\d+(\.\d+)?\.(sp|h|w|r)\b'; Allowed = @('core/constants/app_sizes.dart', 'core/theme/app_font_sizes.dart') },
  @{ Name = 'google_fonts is not allowed for offline app'; Pattern = 'google_fonts'; Allowed = @() },
  @{ Name = 'retired localization API'; Pattern = '\b(AppLocalizations|StageThreeL10n)\b|package:life_game/l10n/'; Allowed = @() },
  @{ Name = 'Arabic UI copy is not allowed'; Pattern = '[\u0600-\u06FF]'; Allowed = @() }
)

Get-ChildItem -Path $libRoot -Recurse -File -Filter '*.dart' | ForEach-Object {
  $relative = $_.FullName.Substring($libRoot.Length + 1).Replace('\', '/')
  if ($relative.EndsWith('.g.dart') -and -not $relative.Contains('hive_registrar')) { return }

  $lines = Get-Content -LiteralPath $_.FullName
  for ($i = 0; $i -lt $lines.Count; $i++) {
    $line = $lines[$i]
    if ($line.TrimStart().StartsWith('//')) { continue }
    foreach ($rule in $rules) {
      $isAllowed = $false
      foreach ($allowedPart in $rule.Allowed) {
        if ($relative.Contains($allowedPart)) { $isAllowed = $true; break }
      }
      if (-not $isAllowed -and $line -match $rule.Pattern) {
        $problems.Add("$relative`:$($i + 1) $($rule.Name)`n    $($line.Trim())")
      }
    }
  }
}

if ($problems.Count -eq 0) {
  Write-Host 'PASS: no architecture rule violations found in lib/.' -ForegroundColor Green
  exit 0
}

Write-Host "FAIL: $($problems.Count) architecture violation(s)." -ForegroundColor Red
$problems | ForEach-Object { Write-Host $_ }
exit 1
