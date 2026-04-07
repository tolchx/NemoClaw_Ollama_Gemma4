param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$ZipPath,
    [string]$SandboxName = $env:SANDBOX_NAME,
    [string]$Distro = $env:WSL_DISTRO,
    [string]$User = $env:WSL_USER
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($SandboxName)) { $SandboxName = "tolch-claw" }
if ([string]::IsNullOrWhiteSpace($Distro)) { $Distro = "Ubuntu" }
if ([string]::IsNullOrWhiteSpace($User)) { $User = "tolch-claw" }

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$zipAbs = (Resolve-Path $ZipPath).Path
$zipWsl = (& wsl.exe -d $Distro -u $User -- wslpath -a ($zipAbs -replace "\\","/")).Trim()
if ([string]::IsNullOrWhiteSpace($zipWsl)) { throw "No se pudo convertir el path a WSL: $zipAbs" }

$scriptWsl = (& wsl.exe -d $Distro -u $User -- wslpath -a (($repoRoot -replace "\\","/") + "/scripts/install_skill_zip.sh")).Trim()
if ([string]::IsNullOrWhiteSpace($scriptWsl)) { throw "No se pudo ubicar install_skill_zip.sh en WSL." }

$cmd = "set -euo pipefail; SANDBOX_NAME='$SandboxName' bash '$scriptWsl' '$zipWsl'"
& wsl.exe -d $Distro -u $User -- bash -lc $cmd
if ($LASTEXITCODE -ne 0) {
    throw "Instalación de skill falló (exit $LASTEXITCODE)."
}
