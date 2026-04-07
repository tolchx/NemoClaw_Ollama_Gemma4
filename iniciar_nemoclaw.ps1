param(
    [string]$Model = $env:NEMOCLAW_MODEL
)

$ErrorActionPreference = "Stop"

$Distro = $env:WSL_DISTRO
if ([string]::IsNullOrWhiteSpace($Distro)) { $Distro = "Ubuntu" }
$WslUser = $env:WSL_USER
if ([string]::IsNullOrWhiteSpace($WslUser)) { $WslUser = "tolch-claw" }
$SandboxName = $env:SANDBOX_NAME
if ([string]::IsNullOrWhiteSpace($SandboxName)) { $SandboxName = "tolch-claw" }

if ([string]::IsNullOrWhiteSpace($Model)) {
    $Model = "gemma4:e4b"
}

$allowedModels = @("gemma4:e2b","gemma4:e4b","gemma4:26b","gemma4:31b")
if ($allowedModels -notcontains $Model) {
    throw "Modelo invalido: '$Model'. Modelos permitidos: $($allowedModels -join ', ')"
}

Write-Host "===================================================" -ForegroundColor Cyan
Write-Host "            NEMOCLAW SECURE LAUNCHER" -ForegroundColor Cyan
Write-Host "===================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "[info] Script: $PSCommandPath"
Write-Host "[info] Modelo seleccionado: $Model"
Write-Host ""

function Invoke-Wsl {
    param(
        [Parameter(Mandatory=$true)][string[]]$Args,
        [switch]$IgnoreExitCode
    )

    & wsl.exe @Args
    $code = $LASTEXITCODE
    if (-not $IgnoreExitCode -and $code -ne 0) {
        throw "WSL command failed (exit $code): wsl.exe $($Args -join ' ')"
    }
}

function Get-WslPath {
    param([Parameter(Mandatory=$true)][string]$WindowsPath)

    $normalized = $WindowsPath -replace "\\", "/"
    $out = & wsl.exe -d $Distro -u $WslUser -- wslpath -a "$normalized"
    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo convertir path a WSL: $WindowsPath"
    }
    return $out.Trim()
}

$repoRoot = (Resolve-Path $PSScriptRoot).Path
$repoRootWsl = Get-WslPath $repoRoot
$ollamaModelsWin = Join-Path $env:USERPROFILE ".ollama"
$ollamaModelsWsl = Get-WslPath $ollamaModelsWin
$ollamaVolume = "${ollamaModelsWsl}:/root/.ollama"

Write-Host "[docker] Verificando Docker Engine dentro de WSL..."
Invoke-Wsl -Args @("-d",$Distro,"-u","root","--","bash","-lc","if ! pgrep -x dockerd >/dev/null 2>/dev/null; then service docker start >/dev/null 2>/dev/null; fi; pgrep -x dockerd >/dev/null 2>/dev/null")

Write-Host "[ollama] Iniciando Ollama dentro de WSL (Docker) y publicando en :11434..."
Invoke-Wsl -Args @(
    "-d",$Distro,"-u","root","--","bash","-lc",
    "docker ps --format '{{.Names}}' > /tmp/docker_ps_names; if ! grep -qx 'ollama-wsl' /tmp/docker_ps_names; then docker ps -a --format '{{.Names}}' > /tmp/docker_psa_names; if grep -qx 'ollama-wsl' /tmp/docker_psa_names; then docker start ollama-wsl >/dev/null; else docker run -d --name ollama-wsl --restart unless-stopped -p 11434:11434 -v '$ollamaVolume' ollama/ollama >/dev/null; fi; fi; docker network connect openshell-cluster-nemoclaw ollama-wsl >/dev/null 2>/dev/null; curl -sS -m 3 http://127.0.0.1:11434/ >/dev/null 2>/dev/null"
)

Write-Host "[gateway] Iniciando OpenShell Gateway (nemoclaw)..."
Invoke-Wsl -Args @(
    "-d",$Distro,"-u",$WslUser,"--","bash","-lc",
    "if [ -f /home/$WslUser/.nemoclaw_env ]; then set -a; . /home/$WslUser/.nemoclaw_env; set +a; fi; openshell gateway start --name nemoclaw --port 8080"
)

Write-Host "[gateway] Verificando estado del Gateway..."
Invoke-Wsl -Args @("-d",$Distro,"-u",$WslUser,"--","bash","-lc","openshell status")

Write-Host "[provider] Configurando provider Ollama (OpenAI-compatible) en OpenShell..."
Invoke-Wsl -Args @(
    "-d",$Distro,"-u",$WslUser,"--","bash","-lc",
    "NEMOCLAW_MODEL=$Model bash '$repoRootWsl/scripts/setup_ollama_provider.sh'"
)

$useSandbox = $env:NEMOCLAW_USE_SANDBOX
if ([string]::IsNullOrWhiteSpace($useSandbox)) { $useSandbox = "0" }

if ($useSandbox -eq "1") {
    Write-Host "[sandbox] Recreando sandbox `"$SandboxName`"..."
    Invoke-Wsl -Args @(
        "-d",$Distro,"-u",$WslUser,"--","bash","-lc",
        "openshell sandbox delete '$SandboxName' >/dev/null 2>/dev/null; exit 0"
    ) -IgnoreExitCode

    Invoke-Wsl -Args @(
        "-d",$Distro,"-u",$WslUser,"--","bash","-lc",
        "timeout 180s openshell sandbox create --name '$SandboxName' --from openclaw --policy '$repoRootWsl/sandbox_policy_ollama.yaml' --no-tty -- echo READY; exit 0"
    )

    Write-Host "[config] Configurando OpenClaw dentro del sandbox (modelo $Model)..."
    Invoke-Wsl -Args @(
        "-d",$Distro,"-u",$WslUser,"--","bash","-lc",
        "SANDBOX_NAME='$SandboxName' bash '$repoRootWsl/scripts/configure_openclaw_in_sandbox.sh' '$Model'"
    ) -IgnoreExitCode
} else {
    Write-Host "[sandbox] Modo local: no se espera compute del sandbox (NEMOCLAW_USE_SANDBOX=0)."
}

Write-Host "[servicios] Reiniciando bridge de Telegram (por si quedo con config vieja)..."
Invoke-Wsl -Args @(
    "-d",$Distro,"-u",$WslUser,"--","bash","-lc",
    "pkill -f '[t]elegram-bridge\\.js' >/dev/null 2>/dev/null; exit 0"
) -IgnoreExitCode

Write-Host "[servicios] Iniciando NemoClaw (Telegram Bridge)..."
$bridgeBat = Join-Path $PSScriptRoot "scripts\\start_bridge_window.bat"
Write-Host "[servicios] Cerrando bridges anteriores (si existen)..."
$wslKillCmd = @'
pids="$(pgrep -f "[t]elegram-bridge\.js" || true)"
if [ -n "$pids" ]; then
  echo "FOUND_BRIDGE_PIDS=$pids"
  kill $pids 2>/dev/null || true
  sleep 0.4
  kill -9 $pids 2>/dev/null || true
fi
pgrep -af "[t]elegram-bridge\.js" || true
'@
Invoke-Wsl -Args @("-d",$Distro,"-u",$WslUser,"--","bash","-lc",$wslKillCmd) -IgnoreExitCode

Start-Process -FilePath $bridgeBat -ArgumentList @($Model) -WorkingDirectory $PSScriptRoot -WindowStyle Normal | Out-Null


Write-Host ""
Write-Host "==================================================="
Write-Host "  NEMOCLAW LANZADO"
Write-Host "  ACCESO: Habla con @Tolclaw_Bot en Telegram"
Write-Host "==================================================="
Write-Host ""
