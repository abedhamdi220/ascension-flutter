[CmdletBinding(SupportsShouldProcess = $true)]
param()

$ErrorActionPreference = 'Stop'
$root = (Get-Location).Path

if (-not (Test-Path -LiteralPath (Join-Path $root 'pubspec.yaml')) -or
    -not (Test-Path -LiteralPath (Join-Path $root '.git'))) {
    throw 'Run this script from the root of the Ascension Flutter Git repository.'
}

$updates = @(
    @{
        Path = 'docs/ARCHITECTURE.md'
        Old = @'
- Starts at `100%` (range `0–100%`).
- Daily decay: **`-20%` at `06:00` local time**.
- Cognitive recovery thresholds:
  - **Stroop Effect / Schulte Table:** `5 min` → `+10%`
  - **Chess Play / Training:** `10 min` → `+10%`
'@
        New = @'
- Starts at `100 points` (range `0–100 points`).
- Daily decay: **`-20 points` at `06:00` local time**.
- On the first run, when no decay checkpoint is stored, the current cycle is recorded without deducting attention. Any later missed `06:00` checkpoints are applied once per cycle.
- Cognitive recovery thresholds:
  - **Stroop Effect / Schulte Table:** `5 min` → `+10 points`
  - **Chess Play / Training:** `10 min` → `+10 points`
'@
    },
    @{
        Path = 'lib/core/services/attention_service.dart'
        Old = @'
    /// Applies the daily -20% focus decay for every 6:00 AM local-time
    /// checkpoint that has passed since the last recorded decay day.
'@
        New = @'
    /// Applies a daily -20-point attention decay for every 6:00 AM local-time
    /// checkpoint that has passed since the last recorded decay day.
'@
    },
    @{
        Path = 'lib/core/constants/economy_config.dart'
        Old = @'
  /// Five minutes of the Stroop effect or Schulte table grants +10% attention.
'@
        New = @'
  /// Five minutes of the Stroop effect or Schulte table grants +10 attention points.
'@
    },
    @{
        Path = 'lib/core/constants/economy_config.dart'
        Old = @'
  /// Ten minutes of chess play or training grants +10% attention.
'@
        New = @'
  /// Ten minutes of chess play or training grants +10 attention points.
'@
    },
    @{
        Path = 'lib/core/constants/economy_config.dart'
        Old = @'
  /// Attention decays by 20% daily at 6:00 a.m. local time.
'@
        New = @'
  /// Attention loses 20 points daily at 6:00 a.m. local time.
'@
    }
)

$planned = @()
foreach ($update in $updates) {
    $path = Join-Path $root $update.Path
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Required file not found: $($update.Path)"
    }

    $content = [System.IO.File]::ReadAllText($path)
    $normalizedContent = $content.Replace("`r`n", "`n")
    $normalizedOld = $update.Old.Replace("`r`n", "`n")
    $normalizedNew = $update.New.Replace("`r`n", "`n")
    if ($normalizedContent.Contains($normalizedNew)) {
        Write-Host "Already corrected: $($update.Path)"
        continue
    }
    if (-not $normalizedContent.Contains($normalizedOld)) {
        throw "Expected original text was not found in $($update.Path). No files have been changed. Review the file manually before applying this update."
    }
    $planned += [pscustomobject]@{ Path = $path; RelativePath = $update.Path; Old = $normalizedOld; New = $normalizedNew }
}

$duplicateImage = Join-Path $root 'docs/assets/screenshots/overview/ascension-overview.webp'
$removeDuplicate = $false
if (Test-Path -LiteralPath $duplicateImage) {
    $textFiles = Get-ChildItem -LiteralPath $root -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object {
            $_.FullName -notmatch '[\\/](\.git|build|\.dart_tool)[\\/]' -and
            $_.Extension -in @('.md', '.yaml', '.yml', '.dart', '.txt', '.ps1') -and
            $_.FullName -ne $PSCommandPath
        }
    $references = $textFiles | Select-String -Pattern 'ascension-overview\.webp' -ErrorAction SilentlyContinue
    if ($references) {
        Write-Warning 'The WebP overview image is referenced by text files; it will NOT be deleted.'
        $references | ForEach-Object { Write-Host "  $($_.Path):$($_.LineNumber)" }
    } else {
        $removeDuplicate = $true
    }
}

$workflowRelative = '.github/workflows/flutter-ci.yml'
$workflowPath = Join-Path $root $workflowRelative
$workflowSource = Join-Path $PSScriptRoot '.github/workflows/flutter-ci.yml'
if (Test-Path -LiteralPath $workflowPath) {
    throw "Workflow already exists at $workflowRelative. Review it manually; this script will not overwrite it."
}
if (-not (Test-Path -LiteralPath $workflowSource)) {
    throw "Workflow template missing from package: $workflowSource"
}

Write-Host ''
Write-Host 'Planned changes (no application logic will be modified):'
$planned | ForEach-Object { Write-Host "  Update wording: $($_.RelativePath)" }
if ($removeDuplicate) { Write-Host '  Remove unreferenced duplicate: docs/assets/screenshots/overview/ascension-overview.webp' }
Write-Host "  Add CI workflow: $workflowRelative"

if (-not $PSCmdlet.ShouldProcess($root, 'Apply Ascension documentation and CI follow-up')) {
    return
}

$backupRoot = Join-Path $env:TEMP ('ascension-quality-backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
foreach ($item in $planned) {
    $relative = $item.RelativePath -replace '/', [System.IO.Path]::DirectorySeparatorChar
    $backupPath = Join-Path $backupRoot $relative
    $backupDirectory = Split-Path -Parent $backupPath
    New-Item -ItemType Directory -Path $backupDirectory -Force | Out-Null
    Copy-Item -LiteralPath $item.Path -Destination $backupPath
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
foreach ($item in $planned) {
    $content = [System.IO.File]::ReadAllText($item.Path)
    $newline = if ($content.Contains("`r`n")) { "`r`n" } else { "`n" }
    $normalizedContent = $content.Replace("`r`n", "`n")
    $updated = $normalizedContent.Replace($item.Old, $item.New)
    if ($newline -eq "`r`n") { $updated = $updated.Replace("`n", "`r`n") }
    [System.IO.File]::WriteAllText($item.Path, $updated, $utf8NoBom)
}

if ($removeDuplicate) {
    Remove-Item -LiteralPath $duplicateImage
}

New-Item -ItemType Directory -Path (Split-Path -Parent $workflowPath) -Force | Out-Null
Copy-Item -LiteralPath $workflowSource -Destination $workflowPath

Write-Host ''
Write-Host 'Follow-up applied. No Dart behavior or app configuration was changed.' -ForegroundColor Green
Write-Host "Original text backups: $backupRoot"
Write-Host 'Next: inspect git diff, run flutter analyze and flutter test, then commit the documentation and CI changes separately.'
