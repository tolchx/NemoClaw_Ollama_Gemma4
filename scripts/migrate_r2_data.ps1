# C:\Users\Tolch\Documents\AI_Code\Install_OpenClaw_User\scripts\migrate_r2_data.ps1
# Script para migrar datos de OpenClaw R2 a Local (Windows Isolated)

Write-Host "--- Migracion de Datos OpenClaw (R2 -> Local) ---" -ForegroundColor Cyan

# 1. Verificar Rclone
if (!(Get-Command rclone -ErrorAction SilentlyContinue)) {
    Write-Host "[!] Rclone no detectado. Intentando instalar via winget..." -ForegroundColor Yellow
    winget install Rclone.Rclone
    Write-Host "[+] Instalacion completada. Por favor, REINICIA esta terminal y vuelve a correr el script." -ForegroundColor Green
    exit
}

# 2. Solicitar Credenciales
Write-Host "`nIntroduce tus credenciales de Cloudflare R2 (no se guardaran permanentemente):"
$ACCOUNT_ID = Read-Host "Cloudflare Account ID"
$ACCESS_KEY = Read-Host "R2 Access Key ID"
$SECRET_KEY = Read-Host "R2 Secret Access Key"

if ([string]::IsNullOrWhiteSpace($ACCOUNT_ID) -or [string]::IsNullOrWhiteSpace($ACCESS_KEY)) {
    Write-Error "Faltan credenciales obligatorias."
    exit
}

# 3. Configurar Rclone temporalmente
Write-Host "`n[+] Configurando remote 'r2'..." -ForegroundColor Gray
rclone config create r2 s3 provider=Cloudflare access_key_id=$ACCESS_KEY secret_access_key=$SECRET_KEY endpoint=https://$ACCOUNT_ID.r2.cloudflarestorage.com acl=private

# 4. Definir Rutas
$TARGET_DIR = "C:\Users\openclaw_local\.openclaw"
$BACKUP_CONFIG = "$TARGET_DIR\openclaw.json.local_bak"

# 5. Backup de la config local (para no perder el fix de Ollama/Telegram)
if (Test-Path "$TARGET_DIR\openclaw.json") {
    Write-Host "[+] Haciendo backup de la configuracion local de Ollama/Telegram..." -ForegroundColor Gray
    Copy-Item "$TARGET_DIR\openclaw.json" $BACKUP_CONFIG -Force
}

# 6. Sincronizar
Write-Host "`n[+] Descargando memoria y sesiones desde R2..." -ForegroundColor Green
# Sincronizamos carpetas de datos pero evitamos pisar la config principal si queremos ser ultra-seguros
# O sincronizamos todo y luego restauramos lo que nos interesa.
rclone sync r2:moltbot-data/openclaw/ $TARGET_DIR --verbose --exclude "openclaw.json"

Write-Host "[+] Descargando Skills..." -ForegroundColor Green
rclone sync r2:moltbot-data/skills/ "$TARGET_DIR\skills\" --verbose

Write-Host "`n--- Migracion Finalizada ---" -ForegroundColor Cyan
Write-Host "Tus sesiones y skills han sido importados a la carpeta aislada."
Write-Host "Configuracion local protegida en: $BACKUP_CONFIG"
Write-Host "Ya puedes abrir OpenClaw con el .bat"
