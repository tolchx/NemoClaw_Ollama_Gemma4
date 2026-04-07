# Script to install Jan for openclaw_local with visible prompt
$installer = "C:\ProgramData\OpenClaw\bin\Jan_0.7.8_x64-setup.exe"
$UserName = "openclaw_local"

Write-Host "[+] Solicitando credenciales para $UserName..." -ForegroundColor Cyan

# This will pop up a native Windows credential dialog
$cred = Get-Credential -UserName $UserName -Message "Ingresa la contraseña para instalar Jan en el entorno aislado (openclaw_local)"

if ($cred) {
    Write-Host "[+] Iniciando instalador..." -ForegroundColor Green
    # Start-Process with -Credential usually works better for showing the child window if the parent is visible
    Start-Process $installer -Credential $cred -WorkingDirectory "C:\" -Wait
    Write-Host "[+] Proceso finalizado." -ForegroundColor Green
} else {
    Write-Host "[!] Cancelado por el usuario." -ForegroundColor Yellow
}
Read-Host "Presiona Enter para cerrar..."
