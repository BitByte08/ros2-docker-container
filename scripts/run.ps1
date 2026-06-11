<#
.SYNOPSIS
    Windows launcher for the ROS 2 dev container.

.DESCRIPTION
    Starts the container in the background (if not already running) and
    execs a shell or one-off command into it. The same container survives
    across `run.ps1` invocations, so multiple terminals each `run.ps1`
    lands in the same place. Apt packages, env tweaks, and background
    processes all persist between calls.

    For explicit lifecycle control, use:
      .\scripts\start.ps1   - detached, no shell
      .\scripts\stop.ps1    - stop + remove container

.PARAMETER Command
    Optional command to run inside the container instead of an interactive
    bash shell.

.EXAMPLE
    .\scripts\run.ps1
    .\scripts\run.ps1 ros2 doctor
    .\scripts\run.ps1 rviz2
#>
[CmdletBinding()]
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Command
)

$ErrorActionPreference = 'Stop'

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot  = Split-Path -Parent $ScriptDir
Set-Location -LiteralPath $RepoRoot

# start.ps1 handles .env, defaults, build, and up -d.
& "$ScriptDir\start.ps1"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$ComposeArgs = @(
    '-f', 'docker-compose.yml',
    '-f', 'docker-compose.wslg.yml'
)

if ($Command -and $Command.Count -gt 0) {
    # Use cmd /c so PowerShell's RemoteException munging of native stderr
    # doesn't interleave with the command's actual stdout.
    $CmdLine = $Command -join ' '
    cmd /c "docker compose $($ComposeArgs -join ' ') exec ros2 $CmdLine"
} else {
    cmd /c "docker compose $($ComposeArgs -join ' ') exec -it ros2 bash"
}
exit $LASTEXITCODE
