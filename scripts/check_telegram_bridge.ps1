param(
    [string]$TailLines = "80"
)

$ErrorActionPreference = "Stop"

$Distro = $env:WSL_DISTRO
if ([string]::IsNullOrWhiteSpace($Distro)) { $Distro = "Ubuntu" }
$User = $env:WSL_USER
if ([string]::IsNullOrWhiteSpace($User)) { $User = "tolch-claw" }
$SandboxName = $env:SANDBOX_NAME
if ([string]::IsNullOrWhiteSpace($SandboxName)) { $SandboxName = "tolch-claw" }

function Invoke-Wsl {
    param([Parameter(Mandatory=$true)][string]$Cmd)
    & wsl.exe -d $Distro -u $User -- bash -lc $Cmd
}

Write-Host "== NemoClaw Telegram Bridge Check =="

Invoke-Wsl "ps -ef | grep '[t]elegram-bridge\\.js' || echo NO_BRIDGE_PROCESS"

Write-Host ""
Write-Host "== Ultimos logs =="
Invoke-Wsl "tail -n $TailLines /home/$User/.nemoclaw_logs/telegram-bridge.log 2>/dev/null || echo NO_LOG"

Write-Host ""
Write-Host "== Estado logs =="
Invoke-Wsl "ls -la /home/$User/.nemoclaw_logs 2>/dev/null || echo NO_LOG_DIR"

Write-Host ""
Write-Host "== Ultimos logs (tmp) =="
Invoke-Wsl "tail -n $TailLines /tmp/nemoclaw-services-$SandboxName/telegram-bridge.log 2>/dev/null || echo NO_TMP_LOG"

Write-Host ""
Write-Host "== Token (presencia) =="
Invoke-Wsl "if [ -f /home/$User/.nemoclaw_env ] && grep -q 'TELEGRAM_BOT_TOKEN=' /home/$User/.nemoclaw_env; then echo TOKEN_PRESENT=yes; else echo TOKEN_PRESENT=no; fi"
