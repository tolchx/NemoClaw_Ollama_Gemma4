param(
    [Parameter(Mandatory=$true)][string]$Package,
    [Parameter(Mandatory=$true)][string]$Bin,
    [string]$SandboxName = $env:SANDBOX_NAME,
    [string]$Distro = $env:WSL_DISTRO,
    [string]$User = $env:WSL_USER
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($SandboxName)) { $SandboxName = "tolch-claw" }
if ([string]::IsNullOrWhiteSpace($Distro)) { $Distro = "Ubuntu" }
if ([string]::IsNullOrWhiteSpace($User)) { $User = "tolch-claw" }

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$scriptWsl = (& wsl.exe -d $Distro -u $User -- wslpath -a (($repoRoot -replace "\\","/") + "/scripts/install_npm_global_in_sandbox.sh")).Trim()
if ([string]::IsNullOrWhiteSpace($scriptWsl)) { throw "No se pudo ubicar install_npm_global_in_sandbox.sh en WSL." }

$cmd = "set -euo pipefail; SANDBOX_NAME='$SandboxName' bash '$scriptWsl' '$Package' '$Bin'"
& wsl.exe -d $Distro -u $User -- bash -lc $cmd
if ($LASTEXITCODE -ne 0) {
    throw "Instalación npm global falló (exit $LASTEXITCODE)."
}
