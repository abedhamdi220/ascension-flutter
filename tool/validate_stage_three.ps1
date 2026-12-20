$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)

function Invoke-CheckedCommand {
  param(
    [Parameter(Mandatory = $true)][string]$Command,
    [Parameter(Mandatory = $true)][string[]]$Arguments
  )
  Write-Host "`n> $Command $($Arguments -join ' ')" -ForegroundColor Cyan
  & $Command @Arguments
  if ($LASTEXITCODE -ne 0) {
    throw "Command failed with exit code $LASTEXITCODE : $Command $($Arguments -join ' ')"
  }
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter SDK is not on PATH. Open a terminal where flutter doctor works.'
}
if (-not (Get-Command dart -ErrorAction SilentlyContinue)) {
  throw 'Dart (the SDK bundled with Flutter) is not on PATH.'
}

Invoke-CheckedCommand 'flutter' @('pub', 'get')
Invoke-CheckedCommand 'dart' @('format', 'lib', 'test', 'tool')
Invoke-CheckedCommand 'flutter' @('gen-l10n')

# Hive CE native-asset hooks target the Windows host for build_runner/test.
# Fail early with a useful message rather than letting a hook produce a long stack trace.
if (-not (Get-Command cl.exe -ErrorAction SilentlyContinue)) {
  throw 'MSVC cl.exe is not visible. Install Visual Studio Build Tools 2022 with Desktop development with C++, then reopen the x64 Native Tools Command Prompt for VS 2022 and rerun this script.'
}

# Use Flutter's pub context so flutter_test is resolved from the active Flutter SDK.
Invoke-CheckedCommand 'flutter' @('pub', 'run', 'build_runner', 'build', '--delete-conflicting-outputs')

Write-Host "`n> PowerShell architecture check" -ForegroundColor Cyan
& (Join-Path $PSScriptRoot 'check_architecture.ps1')
if ($LASTEXITCODE -ne 0) { throw 'Architecture check failed.' }

Invoke-CheckedCommand 'flutter' @('analyze')
Invoke-CheckedCommand 'flutter' @('test')
Invoke-CheckedCommand 'flutter' @('build', 'apk', '--release')
Write-Host "`nPASS: Stage 3 validation completed." -ForegroundColor Green
