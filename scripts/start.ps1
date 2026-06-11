<#
.SYNOPSIS
    Start the ROS 2 dev container in the background (no shell).

.DESCRIPTION
    Equivalent to `docker compose up -d`. Idempotent: no-op if already running.
    The image is built on first call. Use this when you want the container
    to outlive any single shell - e.g. a long-running ros2 launch / rviz2
    that other terminals will exec into.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot  = Split-Path -Parent $ScriptDir
Set-Location -LiteralPath $RepoRoot

# Load .env if present.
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

$env:DISPLAY         = ':0'
$env:WAYLAND_DISPLAY = 'wayland-0'

$ComposeArgs = @(
    '-f', 'docker-compose.yml',
    '-f', 'docker-compose.wslg.yml'
)

# Build the image on first run.
$ImageTag = "ros2-dev-workspace:$($env:ROS_DISTRO)"
$ImageExists = $false
try {
    & docker image inspect $ImageTag *> $null
    if ($LASTEXITCODE -eq 0) { $ImageExists = $true }
} catch { }

if (-not $ImageExists) {
    Write-Host "[start.ps1] image '$ImageTag' not found, building (first run only)..." -ForegroundColor Yellow
    cmd /c "docker compose $($ComposeArgs -join ' ') build >nul 2>&1"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

cmd /c "docker compose $($ComposeArgs -join ' ') up -d >nul 2>&1"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$Status = cmd /c "docker ps --filter name=ros2-dev --format `"{{.Status}}`" 2>nul"
$Id     = cmd /c "docker ps --filter name=ros2-dev --format `"{{.ID}}`" 2>nul"
if ($Status -and $Id) {
    Write-Host "ros2-dev is up  status=$Status  id=$Id" -ForegroundColor Green
} else {
    Write-Host "[start.ps1] container did not come up cleanly" -ForegroundColor Red
    exit 1
}
