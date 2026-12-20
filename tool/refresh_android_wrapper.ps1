param(
    [string]$FlutterExecutable
)

$ErrorActionPreference = 'Stop'

function Invoke-CheckedCommand {
    param(
        [Parameter(Mandatory = $true)][string]$Command,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Command failed with exit code $LASTEXITCODE`: $Command $($Arguments -join ' ')"
    }
}

if ([string]::IsNullOrWhiteSpace($FlutterExecutable)) {
    $flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
    if ($flutterCommand) {
        $FlutterExecutable = $flutterCommand.Source
        if ([string]::IsNullOrWhiteSpace($FlutterExecutable)) {
            $FlutterExecutable = $flutterCommand.Path
        }
    }
}

if ([string]::IsNullOrWhiteSpace($FlutterExecutable) -and $env:FLUTTER_ROOT) {
    $candidate = Join-Path $env:FLUTTER_ROOT 'bin/flutter.bat'
    if (Test-Path $candidate -PathType Leaf) { $FlutterExecutable = $candidate }
}

# Fallback to the Flutter SDK location used by this project's existing Windows workflow.
if ([string]::IsNullOrWhiteSpace($FlutterExecutable)) {
    $candidate = 'F:\src\flutter\bin\flutter.bat'
    if (Test-Path $candidate -PathType Leaf) { $FlutterExecutable = $candidate }
}

if ([string]::IsNullOrWhiteSpace($FlutterExecutable) -or -not (Test-Path $FlutterExecutable -PathType Leaf)) {
    throw 'Flutter was not found. Add flutter to PATH or pass -FlutterExecutable with the path to flutter.bat.'
}

$versionOutput = & $FlutterExecutable --version --machine
if ($LASTEXITCODE -ne 0) {
    throw 'Could not query the installed Flutter SDK version.'
}
$versionInfo = ($versionOutput -join "`n") | ConvertFrom-Json
function ConvertTo-ComparableVersion {
    param([Parameter(Mandatory = $true)][string]$VersionText)

    $match = [regex]::Match($VersionText, '^\s*(\d+\.\d+\.\d+)')
    if (-not $match.Success) {
        throw "Could not parse a semantic version from '$VersionText'."
    }
    return [version]$match.Groups[1].Value
}

$frameworkVersion = ConvertTo-ComparableVersion -VersionText ([string]$versionInfo.frameworkVersion)
$dartVersion = ConvertTo-ComparableVersion -VersionText ([string]$versionInfo.dartSdkVersion)
if ($frameworkVersion -lt [version]'3.50.1' -or $dartVersion -lt [version]'3.14.2') {
    throw "This project expects Flutter 3.50.1+ and Dart 3.14.2+. Flutter 3.50.0 has Android build regressions fixed in 3.50.1. Found Flutter $($versionInfo.frameworkVersion) / Dart $($versionInfo.dartSdkVersion). Update the local Flutter SDK before regenerating Android files."
}

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$androidRoot = Join-Path $projectRoot 'android'
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("life_game_wrapper_seed_" + [guid]::NewGuid().ToString('N'))
$tempAndroid = Join-Path $tempRoot 'android'

try {
    Write-Host 'Generating a temporary Android scaffold with the installed Flutter SDK...'
    Invoke-CheckedCommand -Command $FlutterExecutable -Arguments @(
        'create',
        '--no-pub',
        '--platforms=android',
        '--org=com.example',
        '--project-name=game',
        '--android-language=kotlin',
        $tempRoot
    )

    $wrapperSource = Join-Path $tempAndroid 'gradle/wrapper/gradle-wrapper.jar'
    $unixScript = Join-Path $tempAndroid 'gradlew'
    $windowsScript = Join-Path $tempAndroid 'gradlew.bat'
    foreach ($requiredPath in @($wrapperSource, $unixScript, $windowsScript)) {
        if (-not (Test-Path $requiredPath -PathType Leaf)) {
            throw "Flutter did not generate the expected Gradle wrapper file: $requiredPath"
        }
    }

    # Verify the generated wrapper JAR against Gradle's published 9.5.0 checksum.
    $expectedWrapperJarSha256 = '497c8c2a7e5031f6aa847f88104aa80a93532ec32ee17bdb8d1d2f67a194a9c7'
    $actualWrapperJarSha256 = (Get-FileHash -Path $wrapperSource -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualWrapperJarSha256 -ne $expectedWrapperJarSha256) {
        throw "The generated wrapper JAR is not the verified Gradle 9.5.0 binary. Expected SHA-256 $expectedWrapperJarSha256 but found $actualWrapperJarSha256. Use the Flutter 3.50.1 template or update the wrapper toolchain deliberately."
    }

    $targetWrapperDir = Join-Path $androidRoot 'gradle/wrapper'
    New-Item -ItemType Directory -Force -Path $targetWrapperDir | Out-Null
    Copy-Item $wrapperSource (Join-Path $targetWrapperDir 'gradle-wrapper.jar') -Force
    Copy-Item $unixScript (Join-Path $androidRoot 'gradlew') -Force
    Copy-Item $windowsScript (Join-Path $androidRoot 'gradlew.bat') -Force

    # AGP 9.3.1 requires Gradle 9.5.0 or later. Keep the project's tested pin explicit.
    $wrapperProperties = @'
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
distributionSha256Sum=553c78f50dafcd54d65b9a444649057857469edf836431389695608536d6b746
distributionUrl=https\://services.gradle.org/distributions/gradle-9.5.0-bin.zip
networkTimeout=10000
retries=0
retryBackOffMs=500
validateDistributionUrl=true
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
'@
    Set-Content -Path (Join-Path $targetWrapperDir 'gradle-wrapper.properties') -Value $wrapperProperties -Encoding ascii

    Write-Host 'Gradle Wrapper files refreshed from the installed Flutter SDK.' -ForegroundColor Green
    Write-Host 'The existing app Gradle files, namespace, applicationId, manifests, and Hive data were not changed.'
}
finally {
    if (Test-Path $tempRoot) {
        Remove-Item $tempRoot -Recurse -Force
    }
}
