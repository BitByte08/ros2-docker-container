<#
.SYNOPSIS
    Build the ROS 2 dev container image on Windows.

.DESCRIPTION
    Wrapper around `docker compose build` that loads .env first and forwards
    any extra arguments (e.g. --no-cache) to docker compose.

.EXAMPLE
    .\scripts\build.ps1
    .\scripts\build.ps1 --no-cache
#>
[CmdletBinding()]
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ExtraArgs
)

$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot  = Split-Path -Parent $ScriptDir
Set-Location -LiteralPath $RepoRoot

$EnvFile = Join-Path $RepoRoot '.env'
if (Test-Path -LiteralPath $EnvFile) {
    Get-Content -LiteralPath $EnvFile | ForEach-Object {
        if ($_ -match '^\s*#') { return }
        if ($_ -match '^\s*$') { return }
        if ($_ -match '^\s*([^=]+?)\s*=\s*(.*)\s*$') {
            [Environment]::SetEnvironmentVariable($matches[1], $matches[2], 'Process')
        }
    }
}

if (-not $env:ROS_DISTRO) { $env:ROS_DISTRO = 'jazzy' }
if (-not $env:ROS_USER)   { $env:ROS_USER   = 'ros' }
if (-not $env:USER_UID)   { $env:USER_UID   = '1000' }
if (-not $env:USER_GID)   { $env:USER_GID   = '1000' }

Write-Host "[build.ps1] ROS_DISTRO=$($env:ROS_DISTRO)  UID=$($env:USER_UID):$($env:USER_GID)" -ForegroundColor Cyan

$ComposeArgs = @('-f', 'docker-compose.yml', 'build')
if ($ExtraArgs) { $ComposeArgs += $ExtraArgs }

& docker compose @ComposeArgs
exit $LASTEXITCODE
