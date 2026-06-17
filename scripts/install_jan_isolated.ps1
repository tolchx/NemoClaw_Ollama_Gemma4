# Script to install Jan for openclaw_local
$installer = "$env:USERPROFILE\Downloads\Jan_0.7.8_x64-setup.exe"
$FullUserName = "$env:COMPUTERNAME\openclaw_local"

Write-Host "[+] Iniciando instalador de Jan para $FullUserName..." -ForegroundColor Cyan
Write-Host ">>> Por favor, ingresa la contraseña de '$FullUserName' para proceder con la instalación aislada:" -ForegroundColor Yellow

$Password = Read-Host -AsSecureString
$Cred = New-Object System.Management.Automation.PSCredential($FullUserName, $Password)

# We run the installer. Jan (Electron/NSIS) by default installs to User's AppData/Local.
# Using -WorkingDirectory C:\ to avoid permission issues.
Start-Process $installer -Credential $Cred -WorkingDirectory "C:\" -Wait

Write-Host "[+] Instalacion completada (o ventana del instalador cerrada)." -ForegroundColor Green
Read-Host "Presiona Enter para finalizar..."
