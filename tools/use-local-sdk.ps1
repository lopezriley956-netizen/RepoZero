# 在仓库根目录运行 . .\tools\use-local-sdk.ps1，仅影响当前 PowerShell 会话。
$toolsRoot = Join-Path (Split-Path -Parent $PSScriptRoot) '.tooling'
$localRoot = Join-Path $env:LOCALAPPDATA 'PureRep\02-01'
foreach ($tool in @('flutter\bin\flutter.bat', 'android-sdk\platform-tools\adb.exe')) {
    if (-not (Test-Path -LiteralPath (Join-Path $toolsRoot $tool) -PathType Leaf)) {
        throw "缺少本地工具 $tool。使用系统安装的 SDK 时，直接按 README 运行 Flutter。"
    }
}

$env:FLUTTER_ROOT = Join-Path $toolsRoot 'flutter'
$env:PUB_CACHE = Join-Path $toolsRoot 'pub'
$env:ANDROID_HOME = Join-Path $toolsRoot 'android-sdk'
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
$env:ANDROID_USER_HOME = Join-Path $toolsRoot 'android-user'
$env:ANDROID_AVD_HOME = Join-Path $localRoot 'avd'
$env:GRADLE_USER_HOME = Join-Path $localRoot 'gradle'
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$env:Path = @(
    "$env:FLUTTER_ROOT\bin"
    "$env:ANDROID_HOME\cmdline-tools\latest\bin"
    "$env:ANDROID_HOME\platform-tools"
    "$env:ANDROID_HOME\emulator"
    $env:Path
) -join [IO.Path]::PathSeparator
