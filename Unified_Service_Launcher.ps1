# Master Launcher for OpenClaw Ecosystem (Single Window Mode)
# Captures password once and runs all background services under a single visible terminal.

$ErrorActionPreference = "Stop"
$UserName = "openclaw_local"
$Domain = $env:COMPUTERNAME
$FullUserName = "$Domain\$UserName"

Function Show-Menu {
    Clear-Host
    Write-Host "===========================================" -ForegroundColor Cyan
    Write-Host "   LANZADOR SUPREMO (Modo 1 Sola Ventana)" -ForegroundColor Cyan
    Write-Host "===========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host " Elige que servicios deseas iniciar:"
    Write-Host ""
    Write-Host " [1] Todo (OpenClaw + Voz) - RECOMENDADO"
    Write-Host " [2] Solo OpenClaw + Voz"
    Write-Host " [3] Solo OpenClaw (Base)"
    Write-Host ""
    Write-Host " Nota: Telegram se inicia automáticamente con OpenClaw."
    Write-Host ""
    Write-Host " [0] Salir"
    Write-Host ""
    Return Read-Host "Escribe el numero y presiona ENTER"
}

$choice = Show-Menu
if ($choice -eq "0") { exit }

# --- CREDENTIAL CAPTURE ---
Write-Host ""
Write-Host ">>> Ingresa la contraseña de '$FullUserName' (una sola vez):" -ForegroundColor Yellow
$Password = Read-Host -AsSecureString
$Cred = New-Object System.Management.Automation.PSCredential($FullUserName, $Password)

# --- PREPARE SCRIPT TO RUN INSIDE ISOLATED SESSION ---
# We build a single command line that will run background jobs and then the foreground app.
$LaunchersDir = $PSScriptRoot

$IsolatedCommand = ""

# 1. Start Qwen3-TTS (Hidden)
if ($choice -eq "1" -or $choice -eq "2") {
    $IsolatedCommand += "Write-Host '[+] Iniciando Qwen3-TTS en segundo plano...'; Start-Process powershell -WindowStyle Hidden -ArgumentList '-ExecutionPolicy', 'Bypass', '-Command', 'cd C:\Users\openclaw_local\Documents\qwen3-tts; .\venv\Scripts\python.exe -m uvicorn server:app --host 0.0.0.0 --port 8999'; "
}

# 2. Start Telegram Bot (REMOVED: Now handled natively by OpenClaw to avoid conflicts)
# if ($choice -eq "1") {
#     $IsolatedCommand += "Write-Host '[+] Iniciando Bot de Telegram en segundo plano...'; Start-Process powershell -WindowStyle Hidden -ArgumentList '-ExecutionPolicy', 'Bypass', '-Command', 'cd C:\Users\openclaw_local\Documents\telegram-bot; .\venv\Scripts\python.exe telegram_assistant.py'; "
# }

# 3. Start OpenClaw Core (Visible)
$Helper = "C:\ProgramData\OpenClaw\launch_openclaw_helper.ps1"
$IsolatedCommand += "Write-Host '[+] Lanzando nucleo OpenClaw...'; & '$Helper'"

# --- EXECUTE MASTER WINDOW ---
cls
Write-Host "[+] Iniciando Dashboard web (Invisible)..." -ForegroundColor Green
Start-Process node -ArgumentList "$LaunchersDir\dashboard\server.js" -WindowStyle Hidden

Write-Host "[+] Abriendo ventana maestra para $FullUserName..." -ForegroundColor Green
# We explicitly set -WorkingDirectory to a path the isolated user can access (C:\) 
# because it won't have permissions for the Admin's Documents folder.
Start-Process powershell -Credential $Cred -WorkingDirectory "C:\" -ArgumentList "-NoExit", "-ExecutionPolicy", "Bypass", "-Command", "$IsolatedCommand"


Start-Sleep -Seconds 2
exit
