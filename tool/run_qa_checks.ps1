[CmdletBinding()]
param(
    [string]$FlutterExecutable = 'F:\src\flutter\bin\flutter.bat',
    [string]$DeviceId = '',
    [switch]$BuildReleaseWithDebugSigning
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $FlutterExecutable -PathType Leaf)) {
    throw "Flutter executable not found: $FlutterExecutable. Pass the correct flutter.bat path."
}

$FlutterBinDirectory = Split-Path -Parent $FlutterExecutable
$DartExecutable = Join-Path $FlutterBinDirectory 'dart.bat'
if (-not (Test-Path -LiteralPath $DartExecutable -PathType Leaf)) {
    throw "Dart executable not found beside Flutter: $DartExecutable"
}

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$RequiredAssetDirectories = @(
    'assets/svg', 'assets/png', 'assets/covers', 'assets/pieces',
    'assets/artwork', 'assets/inventory', 'assets/fonts'
)
$MissingAssetDirectories = @(
    $RequiredAssetDirectories | Where-Object {
        -not (Test-Path -LiteralPath (Join-Path $ProjectRoot $_) -PathType Container)
    }
)
$RequiredAssetFiles = @(
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    'assets/fonts/PlayfairDisplay-Variable.ttf'
)
$MissingAssetFiles = @(
    $RequiredAssetFiles | Where-Object {
        -not (Test-Path -LiteralPath (Join-Path $ProjectRoot $_) -PathType Leaf)
    }
)
if ($MissingAssetDirectories.Count -gt 0 -or $MissingAssetFiles.Count -gt 0) {
    $Missing = @($MissingAssetDirectories + $MissingAssetFiles)
    throw "Required project assets are missing: $($Missing -join ', '). Restore the original assets directory before running Flutter tests/build. The uploaded project snapshot did not contain these assets; do not replace them with placeholders."
}
Push-Location $ProjectRoot

function Invoke-QACommand {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$Executable,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    Write-Host "`n===== $Name =====" -ForegroundColor Cyan
    & $Executable @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Name failed with exit code $LASTEXITCODE. Fix this stage before relying on later results."
    }
}

try {
    Write-Host "Project: $ProjectRoot" -ForegroundColor Green
    Invoke-QACommand -Name 'Resolve Flutter dependencies' -Executable $FlutterExecutable -Arguments @('pub', 'get')
    Invoke-QACommand -Name 'Check Dart formatting' -Executable $DartExecutable -Arguments @('format', '--output=none', '--set-exit-if-changed', 'lib', 'test', 'integration_test')
    Invoke-QACommand -Name 'Analyze the project' -Executable $FlutterExecutable -Arguments @('analyze')
    Invoke-QACommand -Name 'Run the complete Flutter test suite with coverage' -Executable $FlutterExecutable -Arguments @('test', '--coverage', '--reporter', 'expanded')

    $AndroidProjectRoot = Join-Path $ProjectRoot 'android'
    $GradleWrapper = Join-Path $AndroidProjectRoot 'gradlew.bat'
    if (-not (Test-Path -LiteralPath $GradleWrapper -PathType Leaf)) {
        throw "Android Gradle wrapper not found: $GradleWrapper"
    }

    function Invoke-GradleQACommand {
        param(
            [Parameter(Mandatory = $true)][string]$Name,
            [Parameter(Mandatory = $true)][string[]]$Arguments
        )

        Push-Location $AndroidProjectRoot
        try {
            Invoke-QACommand -Name $Name -Executable '.\gradlew.bat' -Arguments $Arguments
        }
        finally {
            Pop-Location
        }
    }

    Invoke-QACommand -Name 'Refresh Android plugin registration for the current Flutter dependency graph' -Executable $FlutterExecutable -Arguments @('build', 'apk', '--config-only')
    Invoke-GradleQACommand -Name 'Run Android native unit tests' -Arguments @(':app:testDebugUnitTest')

    Invoke-QACommand -Name 'Build the Android debug APK' -Executable $FlutterExecutable -Arguments @('build', 'apk', '--debug')

    if (-not [string]::IsNullOrWhiteSpace($DeviceId)) {
        # Integration test setup clears SharedPreferences and Hive. Refuse to
        # run it against a physical phone unless the caller deliberately uses
        # the manual test command outside this guarded QA script.
        $AdbExecutable = $null
        $AdbCommand = Get-Command 'adb' -ErrorAction SilentlyContinue
        if ($null -ne $AdbCommand) {
            $AdbExecutable = $AdbCommand.Source
        }
        else {
            $AdbCandidates = @()
            if (-not [string]::IsNullOrWhiteSpace($env:ANDROID_SDK_ROOT)) {
                $AdbCandidates += (Join-Path $env:ANDROID_SDK_ROOT 'platform-tools\adb.exe')
            }
            if (-not [string]::IsNullOrWhiteSpace($env:ANDROID_HOME)) {
                $AdbCandidates += (Join-Path $env:ANDROID_HOME 'platform-tools\adb.exe')
            }
            if (-not [string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
                $AdbCandidates += (Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe')
            }
            $AdbExecutable = $AdbCandidates |
                Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
                Select-Object -First 1
        }

        if ([string]::IsNullOrWhiteSpace($AdbExecutable)) {
            throw 'ADB was not found. Integration tests were not started because they can reset app data.'
        }

        $AvdResult = & $AdbExecutable -s $DeviceId emu avd name 2>&1
        $AvdExitCode = $LASTEXITCODE
        $AvdName = [string]($AvdResult | Select-Object -First 1)
        if ($AvdExitCode -ne 0 -or [string]::IsNullOrWhiteSpace($AvdName) -or $AvdName -match 'error:') {
            throw "Refusing destructive Integration Tests on '$DeviceId'. The target did not identify itself as an Android Emulator. Use a disposable AVD, not a personal phone."
        }
        Write-Host "Integration target verified as Android Emulator: $AvdName" -ForegroundColor Green

        Invoke-QACommand -Name 'Run app user journey integration tests' -Executable $FlutterExecutable -Arguments @('test', 'integration_test/app_user_journeys_test.dart', '--device-id', $DeviceId, '--reporter', 'expanded')
        Invoke-QACommand -Name 'Run Business persistence integration tests' -Executable $FlutterExecutable -Arguments @('test', 'integration_test/business_integration_test.dart', '--device-id', $DeviceId, '--reporter', 'expanded')
    }
    else {
        Write-Host 'Skipping Integration Tests. Pass -DeviceId for a disposable Android Emulator (for example emulator-5554).' -ForegroundColor Yellow
    }

    if ($BuildReleaseWithDebugSigning) {
        Invoke-GradleQACommand -Name 'Build a local Release APK (Debug-signing fallback is enabled; verify the configured keystore before distribution)' -Arguments @(':app:assembleRelease', '-PallowDebugReleaseSigning=true')
    }

    Write-Host "`nAll configured QA commands completed successfully." -ForegroundColor Green
    Write-Host 'Coverage report: coverage/lcov.info'
}
finally {
    Pop-Location
}
