param(
    [string]$SandboxName = $env:SANDBOX_NAME,
    [string]$Distro = $env:WSL_DISTRO,
    [string]$User = $env:WSL_USER
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($SandboxName)) { $SandboxName = "tolch-claw" }
if ([string]::IsNullOrWhiteSpace($Distro)) { $Distro = "Ubuntu" }
if ([string]::IsNullOrWhiteSpace($User)) { $User = "tolch-claw" }

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$scriptWsl = (& wsl.exe -d $Distro -u $User -- wslpath -a (($repoRoot -replace "\\","/") + "/scripts/install_agent_browser.sh")).Trim()
if ([string]::IsNullOrWhiteSpace($scriptWsl)) { throw "No se pudo ubicar install_agent_browser.sh en WSL." }

$cmd = "set -euo pipefail; SANDBOX_NAME='$SandboxName' bash '$scriptWsl'"
& wsl.exe -d $Distro -u $User -- bash -lc $cmd
if ($LASTEXITCODE -ne 0) {
    throw "Instalación de agent-browser falló (exit $LASTEXITCODE)."
}
