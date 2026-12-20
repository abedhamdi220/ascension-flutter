$ErrorActionPreference = 'Stop'
$libRoot = Join-Path (Get-Location) 'lib'
if (-not (Test-Path $libRoot)) {
  throw 'Run this script from the Flutter project root.'
}

$rules = @(
  @{ Name = 'Color(0x...) outside AppColors'; Pattern = 'Color\(\s*0x'; Allowed = @('core/theme/app_colors.dart') },
  @{ Name = 'Colors.* outside core/theme'; Pattern = '\bColors\.(?!transparent\b)\w+'; Allowed = @('core/theme/') },
  @{ Name = 'DateTime.now() outside Clock'; Pattern = 'DateTime\.now\('; Allowed = @('core/clock.dart') },
  @{ Name = 'Hive initialization outside HiveService'; Pattern = 'Hive\.(init|initFlutter|registerAdapter|registerAdapters|openBox)\b'; Allowed = @('hive_service.dart', 'hive_registrar.g.dart') },
  @{ Name = 'direct ScreenUtil units outside shared size definitions'; Pattern = '\b\d+(\.\d+)?\.(sp|h|w|r)\b'; Allowed = @('core/constants/app_sizes.dart', 'core/theme/app_font_sizes.dart') },
  @{ Name = 'google_fonts is not allowed for offline app'; Pattern = 'google_fonts'; Allowed = @() }
)

$problems = [System.Collections.Generic.List[string]]::new()
Get-ChildItem -Path $libRoot -Recurse -File -Filter '*.dart' | ForEach-Object {
  $relative = $_.FullName.Substring($libRoot.Length + 1).Replace('\', '/')
  if ($relative.EndsWith('.g.dart') -and -not $relative.Contains('hive_registrar')) { return }
  if ($relative -like 'l10n/app_localizations*') { return }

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
