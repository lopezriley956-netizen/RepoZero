#requires -Version 7.0
[CmdletBinding()]
param([switch]$Offline)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Push-Location -LiteralPath $root
try {
    foreach ($program in 'git', 'flutter', 'dart') {
        Get-Command $program -ErrorAction Stop | Out-Null
    }

    function Invoke-PureRepCheck([string]$Program, [string[]]$Options) {
        Write-Host "> $Program $($Options -join ' ')"
        & $Program @Options
        if ($LASTEXITCODE -ne 0) {
            throw "$Program 退出码为 $LASTEXITCODE，请处理上面的错误。"
        }
    }

    # 生成文案前先保护本机改动，禁止把还没提交的译文覆盖掉。
    $protected = @('pubspec.yaml', 'pubspec.lock', 'l10n.yaml', 'lib/l10n')
    $pending = @(git status --porcelain -- @protected)
    if ($LASTEXITCODE -ne 0 -or $pending.Count) {
        throw '请先核对仓库、依赖和本地化文件的改动，脚本已停止。'
    }
    Invoke-PureRepCheck git @('status', '--short', '--branch')
    Invoke-PureRepCheck flutter @('--no-version-check', '--version')
    Invoke-PureRepCheck dart @('--version')
    $options = @('--no-version-check', 'pub', 'get', '--enforce-lockfile')
    if ($Offline) { $options += '--offline' }
    Invoke-PureRepCheck flutter $options
    Invoke-PureRepCheck flutter @('--no-version-check', 'gen-l10n')
    Invoke-PureRepCheck dart @('format', '--output=none', '--set-exit-if-changed', 'lib', 'test', 'tool')
    Invoke-PureRepCheck flutter @('--no-version-check', 'analyze', '--no-pub')
    Invoke-PureRepCheck flutter @('--no-version-check', 'test', '--no-pub', '--concurrency=2', '--reporter', 'expanded')
    Invoke-PureRepCheck git @('diff', '--check')
    Invoke-PureRepCheck git @('status', '--short', '--branch')
    $changes = @(git status --porcelain -- @protected)
    if ($LASTEXITCODE -ne 0 -or $changes.Count) {
        throw '依赖或本地化文件发生变化。请核对 SDK 和差异，保留现场。'
    }
    Write-Host 'Flutter 环境检查通过。未构建 APK，未操作手机。'
} finally {
    Pop-Location
}
