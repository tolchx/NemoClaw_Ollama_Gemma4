# NVIDIA NemoClaw Setup Launcher for Windows WSL2
# Run this script after reboot to start the NVIDIA installation within Ubuntu

param(
    [string]$Distro = "Ubuntu",
    [string]$User = "tolch-claw",
    [switch]$NoPause
)

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "   NVIDIA NEMOCLAW INSTALLER (WSL2)       " -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

$distro = $Distro
$user = $User

if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
    Write-Host "[!] Error: wsl.exe no esta disponible en este sistema." -ForegroundColor Red
    Write-Host "Abre PowerShell como Administrador y ejecuta: wsl --install -d Ubuntu" -ForegroundColor Yellow
    if (-not $NoPause) { Read-Host "Presiona ENTER para cerrar..." }
    exit 1
}

$wslSvc = Get-Service -Name wslservice, LxssManager -ErrorAction SilentlyContinue
if (-not $wslSvc) {
    Write-Host "[!] Error: WSL no parece estar instalado/habilitado (servicio LxssManager no encontrado)." -ForegroundColor Red
    Write-Host "Abre PowerShell como Administrador y ejecuta: wsl --install -d Ubuntu" -ForegroundColor Yellow
    Write-Host "Luego reinicia Windows y vuelve a ejecutar este script." -ForegroundColor Yellow
    if (-not $NoPause) { Read-Host "Presiona ENTER para cerrar..." }
    exit 1
}

Write-Host "[+] Verificando estado de WSL..." -ForegroundColor Green
$status = (wsl -d $distro -e echo "OK" 2>$null) -match "OK"

if ($status) {
    Write-Host "[+] Iniciando instalacion de OpenShell y NemoClaw..." -ForegroundColor Yellow
    Write-Host "[!] Esto puede pedir tu contraseña de Linux." -ForegroundColor Gray
    
    # Run the combined installer inside the WSL distribution
    wsl -d $distro -u $user -- bash -c "cd ~ && curl -LsSf https://raw.githubusercontent.com/NVIDIA/OpenShell/main/install.sh | sh && curl -fsSL https://www.nvidia.com/nemoclaw.sh | bash"
    
    Write-Host "[OK] Instalacion completada." -ForegroundColor Green
    Write-Host "Para iniciar NemoClaw en el futuro, usa: wsl -d $distro -u $user -- nemoclaw [nombre-del-sandbox] connect" -ForegroundColor Cyan
}
else {
    Write-Host "[!] Error: La distribucion '$distro' no se encontro." -ForegroundColor Red
}

if (-not $NoPause) { Read-Host "Presiona ENTER para cerrar..." }
