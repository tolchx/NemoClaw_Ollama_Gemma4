# C:\Users\Tolch\Documents\AI_Code\Install_OpenClaw_User\scripts\setup_whisper_isolated.ps1
param(
    [switch]$InstallDockerGroup = $false
)

Write-Host "=== Configuracion de Whisper STT Container ===" -ForegroundColor Cyan

if ($InstallDockerGroup) {
    Write-Host "[*] Añadiendo usuario openclaw_local al grupo docker-users..." -ForegroundColor Yellow
    try {
        Add-LocalGroupMember -Group "docker-users" -Member "openclaw_local" -ErrorAction Stop
        Write-Host "✅ Usuario añadido exitosamente al grupo de Docker." -ForegroundColor Green
    }
    catch {
        Write-Host "⚠ Error al añadir al grupo. Verifica que ejecutas la terminal como Administrador." -ForegroundColor Red
    }
}

Write-Host "`n[1/4] Verificando Docker..." -ForegroundColor Magenta
if (Get-Command docker -ErrorAction SilentlyContinue) {
    docker --version
}
else {
    Write-Host "❌ Docker no esta instalado o no se encuentra en el PATH." -ForegroundColor Red
    exit 1
}

Write-Host "`n[2/4] Verificando contenedor existente..." -ForegroundColor Magenta
$existing = docker ps -a -q -f name=whisper-stt
if ($existing) {
    Write-Host "   -> Eliminando contenedor existente whisper-stt..."
    docker rm -f whisper-stt | Out-Null
}
else {
    Write-Host "   -> No hay contenedores previos con ese nombre."
}

Write-Host "`n[3/4] Inicializando Whisper container..." -ForegroundColor Magenta
Write-Host "Esto puede tomar unos segundos la primera vez (descarga del modelo y binarios)..." -ForegroundColor DarkGray
# USAMOS LA IMAGEN OFICIAL CORRECTA: ghcr.io/ggml-org/whisper.cpp:main
docker run -d --name whisper-stt -p 8080:8080 ghcr.io/ggml-org/whisper.cpp:main

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n[4/4] ✅ Contenedor Whisper inicializado con exito!" -ForegroundColor Green
    Write-Host "API disponible en: http://127.0.0.1:8080"
}
else {
    Write-Host "`n[ERROR] No se pudo crear el contenedor. Verifica que Docker Engine se este ejecutando." -ForegroundColor Red
}
