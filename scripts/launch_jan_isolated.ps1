# Launcher script for Jan under isolated user (openclaw_local)
$UserName = "openclaw_local"
$Domain = $env:COMPUTERNAME
$FullUserName = "$Domain\$UserName"
$JanExe = "C:\Users\openclaw_local\AppData\Local\Programs\Jan\Jan.exe"

Clear-Host
Write-Host "============================" -ForegroundColor Cyan
Write-Host "   LANZADOR DE JAN (AISLADO)" -ForegroundColor Cyan
Write-Host "============================" -ForegroundColor Cyan
Write-Host ""
Write-Host ">>> Ingresa la contraseña de '$FullUserName':" -ForegroundColor Yellow

$Password = Read-Host -AsSecureString
$Cred = New-Object System.Management.Automation.PSCredential($FullUserName, $Password)

Write-Host "[+] Iniciando Jan como $FullUserName..." -ForegroundColor Green

# Use ShellExecute false to correctly handle the credential-based process start for a GUI app
Start-Process -FilePath $JanExe -Credential $Cred -WorkingDirectory "C:\"

Start-Sleep -Seconds 2
exit
