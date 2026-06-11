<#
.SYNOPSIS
    Stop the ROS 2 dev container (keeps named volumes and ./workspace).

.DESCRIPTION
    Equivalent to `docker compose down`. The container is removed but the
    ccache / colcon named volumes and the ./workspace bind-mount survive.
    To wipe everything (including caches), run `docker compose down -v`.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot  = Split-Path -Parent $ScriptDir
Set-Location -LiteralPath $RepoRoot

$ComposeArgs = @(
    '-f', 'docker-compose.yml',
    '-f', 'docker-compose.wslg.yml'
)

cmd /c "docker compose $($ComposeArgs -join ' ') down"
exit $LASTEXITCODE
