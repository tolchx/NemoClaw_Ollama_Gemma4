param(
    [int]$Port = 3005,
    [string]$Model = "gemma4:e2b",
    [string]$Distro = $env:WSL_DISTRO,
    [string]$User = $env:WSL_USER
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($Distro)) { $Distro = "Ubuntu" }
if ([string]::IsNullOrWhiteSpace($User)) { $User = "tolch-claw" }

function Invoke-Wsl {
    param([Parameter(Mandatory=$true)][string]$Cmd)
    & wsl.exe -d $Distro -u $User -- bash -lc "$Cmd"
    if ($LASTEXITCODE -ne 0) {
        throw "WSL command failed ($LASTEXITCODE): $Cmd"
    }
}

Write-Host "== Dashboard OpenClaw (Windows) =="
Write-Host "Modelo: $Model"
Write-Host "Puerto: $Port"

Write-Host ""
Write-Host "== Versiones =="
Invoke-Wsl "openshell --version"
Invoke-Wsl "nemoclaw --version"
Invoke-Wsl "openshell --gateway nemoclaw status | sed -n '1,120p' || true"

Write-Host ""
Write-Host "== Levantando panel web (servidor Node) en el sandbox y exponiendo a localhost =="
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$repoRootWsl = (& wsl.exe -d $Distro -u $User -- wslpath -a $repoRoot.Path).Trim()
Invoke-Wsl "PORT=$Port bash '$repoRootWsl/scripts/test_openclaw_webserver.sh' '$Model'"

$baseUrl = "http://localhost:$Port"
Write-Host ""
Write-Host "== Abriendo navegador =="
Start-Process "$baseUrl/"

Write-Host ""
Write-Host "== Verificando health y respuesta =="
$health = Invoke-WebRequest -Uri "$baseUrl/health" -UseBasicParsing -TimeoutSec 10
Write-Host "[health] HTTP $($health.StatusCode) -> $($health.Content)"

$root = Invoke-WebRequest -Uri "$baseUrl/" -UseBasicParsing -TimeoutSec 10
Write-Host "[root] HTTP $($root.StatusCode) -> $($root.Content)"

Write-Host ""
Write-Host "== OK =="
Write-Host "Panel:  $baseUrl/"
Write-Host "Health: $baseUrl/health"
