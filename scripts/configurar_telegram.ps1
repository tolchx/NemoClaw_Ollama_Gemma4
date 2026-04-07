param(
    [switch]$SetAllowedChats
)

$ErrorActionPreference = "Stop"

Write-Host "== Configuracion de Telegram (NemoClaw) =="
Write-Host "Esto guarda TELEGRAM_BOT_TOKEN en ~/.nemoclaw_env (WSL)."
Write-Host ""

$Distro = $env:WSL_DISTRO
if ([string]::IsNullOrWhiteSpace($Distro)) { $Distro = "Ubuntu" }
$User = $env:WSL_USER
if ([string]::IsNullOrWhiteSpace($User)) { $User = "tolch-claw" }
$EnvFile = "/home/$User/.nemoclaw_env"

$secure = Read-Host "Pegá el TELEGRAM_BOT_TOKEN (BotFather) y presioná Enter" -AsSecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try {
    $token = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
}

$token = $token.Trim()
if ([string]::IsNullOrWhiteSpace($token)) {
    throw "Token vacío. Abortando."
}

$tokenPattern = '^\d+:[A-Za-z0-9_-]{30,}$'
if ($token -notmatch $tokenPattern) {
    throw "Formato de TELEGRAM_BOT_TOKEN inválido. Debe ser como '123456789:AA...'."
}

$allowedChats = $null
if ($SetAllowedChats) {
    $allowedChats = Read-Host "ALLOWED_CHAT_IDS (opcional, separados por coma). Dejá vacío para aceptar todos"
    if (-not [string]::IsNullOrWhiteSpace($allowedChats)) {
        $allowedChats = $allowedChats.Trim()
    }
}

$payload = @{
    token = $token
    allowedChatIds = $allowedChats
} | ConvertTo-Json -Compress

$python = @"
import json
import re
import sys
from pathlib import Path

data = json.load(sys.stdin)
token = (data.get('token') or '').strip()
allowed = (data.get('allowedChatIds') or '').strip()

if not token:
    raise SystemExit('missing token')
if not re.match(r'^\d+:[A-Za-z0-9_-]{30,}$', token):
    raise SystemExit('invalid token format')

env_file = Path('$EnvFile')
existing = env_file.read_text(encoding='utf-8', errors='ignore').splitlines() if env_file.exists() else []
kept = []
for line in existing:
    if line.startswith('NVIDIA_API_KEY='):
        kept.append(line.strip())

out = []
out.extend(kept)
out.append(f'TELEGRAM_BOT_TOKEN={token}')
if allowed:
    out.append(f'ALLOWED_CHAT_IDS={allowed}')
env_file.write_text('\n'.join(out) + '\n', encoding='utf-8')
try:
    env_file.chmod(0o600)
except Exception:
    pass
print('OK')
"@

($payload + "`n") | & wsl.exe -d $Distro -u $User -- python3 -c "$python" | Out-Host
if ($LASTEXITCODE -ne 0) {
    throw "Fallo al escribir $EnvFile"
}

Write-Host ""
Write-Host "== Verificando token contra Telegram (getMe) =="
$check = @"
import json
import subprocess
from pathlib import Path
import re

s = Path('$EnvFile').read_text(encoding='utf-8', errors='ignore')
m = re.search(r'^TELEGRAM_BOT_TOKEN=(.+)$', s, re.M)
if not m:
    raise SystemExit('missing TELEGRAM_BOT_TOKEN in env')
token = m.group(1).strip()
url = f'https://api.telegram.org/bot{token}/getMe'
out = subprocess.check_output(['curl','-sS','-m','12',url], text=True)
data = json.loads(out)
if not data.get('ok'):
    print('ERROR', data.get('error_code'), data.get('description'))
    raise SystemExit(2)
u = (data.get('result') or {}).get('username')
print('OK', '@' + u if u else '')
"@
& wsl.exe -d $Distro -u $User -- python3 -c "$check" | Out-Host
if ($LASTEXITCODE -ne 0) {
    throw "El token no es válido o no hay conectividad con Telegram."
}

Write-Host ""
Write-Host "[ok] Token guardado. Ahora reiniciá NemoClaw:"
Write-Host "  iniciar_nemoclaw.bat"
