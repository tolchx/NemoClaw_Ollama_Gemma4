# Launcher script for OpenClaw under isolated user (openclaw_local) - VERSION LIMPIA
$env:OLLAMA_MODELS = "C:\Users\openclaw_local\.ollama\models"
$TotpScript = "C:\ProgramData\OpenClaw\totp_verify.ps1"

# --- 2FA Verification ---
if (Test-Path $TotpScript) {
    powershell -ExecutionPolicy Bypass -File $TotpScript
    if ($LASTEXITCODE -ne 0) { exit 1 }
}
else {
    Write-Host "[!] Script de TOTP no encontrado." -ForegroundColor Yellow
}

$npmGlobal = "$env:APPDATA\npm"
# Asegurar que el usuario aislado instale npm globales en su propio perfil
npm config set prefix "$npmGlobal"
if ($env:PATH -notlike "*$npmGlobal*") { $env:PATH = "$npmGlobal;$env:PATH" }

# Inyectar el Path de Ollama Aislado
$ollamaExe = "C:\Users\openclaw_local\AppData\Local\Programs\Ollama\ollama.exe"
$ollamaDir = "C:\Users\openclaw_local\AppData\Local\Programs\Ollama"
if ($env:PATH -notlike "*$ollamaDir*") { $env:PATH = "$ollamaDir;$env:PATH" }

# --- Asegurar que Ollama está corriendo en el usuario aislado ---
Write-Host "[+] Iniciando motor Ollama en fondo (Modo Aislado)..." -ForegroundColor Cyan
$ollamaProc = Get-Process "ollama" -ErrorAction SilentlyContinue
if (-not $ollamaProc) {
    Start-Process $ollamaExe "serve" -WindowStyle Hidden -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3 # Darle tiempo a levantar la API
}

# --- Model Selection Menu ---
Clear-Host
Write-Host "=====================================" -ForegroundColor Cyan
Write-Host "   SISTEMA DE SELECCION DE MODELO      " -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan
Write-Host "1) Qwen 3.5 (27B)        - El actual [Equilibrio]"
Write-Host "2) DeepSeek R1 (70B)     - Lo mas inteligente [Razonamiento]"
Write-Host "3) Qwen 2.5 Coder (32B)  - Lo mas rapido [Programacion]"
Write-Host "4) Llama 3.3 (70B)       - Estabilidad [General]"
Write-Host "5) Qwen 2.5 (7B)         - Ultra-Rapido [Ideal Telegram/Chat]"
Write-Host "6) Gemma 4 (26B)         - Nuevo [Eficiencia]"
Write-Host "7) Gemma 4 (31B)         - Nuevo [Potencia]"
Write-Host "=====================================" -ForegroundColor Cyan

$choice = Read-Host "Elija una opcion (1-7) [Default=1]"
if ($null -eq $choice -or $choice -eq "") { $choice = "1" }

$modelTag = switch ($choice) {
    "1" { "qwen3.5:27b" }
    "2" { "deepseek-r1:70b" }
    "3" { "qwen2.5-coder:32b" }
    "4" { "llama3.3:70b" }
    "5" { "qwen2.5:7b" }
    "6" { "gemma4:26b" }
    "7" { "gemma4:31b" }
    default { "qwen3.5:27b" }
}

$modelId = "ollama/$modelTag"

# --- Verify Model availability via REST API ---
Write-Host ""
Write-Host "[+] Verificando disponibilidad de $modelTag..." -ForegroundColor Yellow

$modelExists = $false
try {
    $tagsReq = Invoke-RestMethod -Uri "http://localhost:11434/api/tags" -ErrorAction Stop
    $models = $tagsReq.models | Select-Object -ExpandProperty name
    if ($models -contains $modelTag) {
        $modelExists = $true
    }
}
catch {
    Write-Host "[!] API de Ollama no responde en el puerto 11434" -ForegroundColor Yellow
}

if (-not $modelExists) {
    Write-Host "[!] El modelo no esta descargado localmente." -ForegroundColor Cyan
    Write-Host "[!] Iniciando descarga segura (aislada). Esto puede tomar tiempo..." -ForegroundColor Cyan
    if (Test-Path $ollamaExe) {
        & $ollamaExe pull $modelTag
    }
    else {
        Write-Host "[ERROR] El ejecutable $ollamaExe no aparece." -ForegroundColor Red
        Read-Host "Enter para continuar.."
    }
}
else {
    Write-Host "[OK] Modelo $modelTag listo para usar." -ForegroundColor Green
}

# --- Launch OpenClaw ---
$openclawJs = "$env:APPDATA\npm\node_modules\openclaw\openclaw.mjs"

function Import-DotEnvIfPresent {
    param([string]$EnvPath)
    if (-not (Test-Path $EnvPath)) { return }
    $lines = Get-Content $EnvPath -ErrorAction SilentlyContinue
    foreach ($line in $lines) {
        $lineSafe = ""
        if ($null -ne $line) { $lineSafe = [string]$line }
        $t = $lineSafe.Trim()
        if ($t -eq "" -or $t.StartsWith("#")) { continue }
        $m = [regex]::Match($t, '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$')
        if (-not $m.Success) { continue }
        $k = $m.Groups[1].Value
        $v = $m.Groups[2].Value.Trim()
        if (($v.StartsWith("'") -and $v.EndsWith("'")) -or ($v.StartsWith('"') -and $v.EndsWith('"'))) {
            if ($v.Length -ge 2) { $v = $v.Substring(1, $v.Length - 2) }
        }
        $existing = [Environment]::GetEnvironmentVariable($k, "Process")
        if ([string]::IsNullOrWhiteSpace($existing)) {
            [Environment]::SetEnvironmentVariable($k, $v, "Process")
        }
    }
}

$repoRoot = Split-Path -Parent $PSScriptRoot
Import-DotEnvIfPresent -EnvPath (Join-Path $repoRoot ".env")

if (-not (Test-Path $openclawJs)) {
    Write-Host "[!] openclaw no encontrado en $env:APPDATA\npm. Instalando..." -ForegroundColor Yellow
    npm install -g openclaw
}

if (Test-Path $openclawJs) {
    Write-Host ""
    Write-Host "Configurando OpenClaw para usar: $modelId" -ForegroundColor Green
    # --- PATCH CONFIG: Limpiar claves invalidas y setear modelo ---
    Write-Host "[+] Configurando OpenClaw..." -ForegroundColor Cyan
    $cfg = "$env:USERPROFILE\.openclaw\openclaw.json"
    
    if (Test-Path $cfg) {
        $raw2 = Get-Content $cfg -Raw | ConvertFrom-Json
        
        # 1. Asegurar estrutura base
        if (-not $raw2.gateway) { $raw2 | Add-Member -Type NoteProperty -Name "gateway" -Value ([PSCustomObject]@{}) -Force }
        if (-not $raw2.PSObject.Properties['agents']) { $raw2 | Add-Member -Type NoteProperty -Name "agents" -Value ([PSCustomObject]@{ defaults = [PSCustomObject]@{} }) -Force }
        if (-not $raw2.agents.PSObject.Properties['defaults']) { $raw2.agents | Add-Member -Type NoteProperty -Name "defaults" -Value ([PSCustomObject]@{}) -Force }

        # 2. Configurar Modelo
        Write-Host "    [ok] Modelo configurado: $modelId" -ForegroundColor Green
        $raw2.agents.defaults.model = $modelId

        # 3. Forzar token conocido y desactivar pairing
        $knownToken = [Environment]::GetEnvironmentVariable("OPENCLAW_GATEWAY_TOKEN", "Process")
        if ([string]::IsNullOrWhiteSpace($knownToken)) {
            $secure = Read-Host "OPENCLAW_GATEWAY_TOKEN" -AsSecureString
            $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
            try { $knownToken = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) }
            finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
            if ($null -eq $knownToken) { $knownToken = "" }
            $knownToken = ([string]$knownToken).Trim()
            if ([string]::IsNullOrWhiteSpace($knownToken)) {
                Write-Host "[ERROR] OPENCLAW_GATEWAY_TOKEN requerido (definilo en .env o como variable de entorno)." -ForegroundColor Red
                exit 1
            }
            [Environment]::SetEnvironmentVariable("OPENCLAW_GATEWAY_TOKEN", $knownToken, "Process")
        }
        if (-not $raw2.gateway.PSObject.Properties['controlUi']) { 
            $raw2.gateway | Add-Member -Type NoteProperty -Name "controlUi" -Value ([PSCustomObject]@{ 
                dangerouslyDisableDeviceAuth = $true;
                allowInsecureAuth = $true 
            }) -Force
        } else {
            $raw2.gateway.controlUi.dangerouslyDisableDeviceAuth = $true
            $raw2.gateway.controlUi.allowInsecureAuth = $true
            if ($raw2.gateway.controlUi.PSObject.Properties['trustLoopback']) {
                $raw2.gateway.controlUi.PSObject.Properties.Remove('trustLoopback')
            }
        }

        # 4. Proxies de Confianza y Auth
        $cfProxies = @("127.0.0.1", "::1", "172.64.0.0/13", "141.101.64.0/18", "162.158.0.0/15", "108.162.192.0/18", "190.93.240.0/20", "188.114.96.0/20", "197.234.240.0/22", "198.41.128.0/17", "104.16.0.0/13", "104.24.0.0/14", "172.64.0.0/13", "131.0.72.0/22")
        if (-not $raw2.gateway.PSObject.Properties['trustedProxies']) {
            $raw2.gateway | Add-Member -Type NoteProperty -Name "trustedProxies" -Value $cfProxies -Force
        } else { $raw2.gateway.trustedProxies = $cfProxies }

        if (-not $raw2.gateway.PSObject.Properties['auth']) { 
            $raw2.gateway | Add-Member -Type NoteProperty -Name "auth" -Value ([PSCustomObject]@{ 
                mode = "token"; token = $knownToken; allowTailscale = $true; rateLimit = [PSCustomObject]@{ maxAttempts = 1000 }
            }) -Force
        } else { 
            $raw2.gateway.auth.mode = "token"
            $raw2.gateway.auth.token = $knownToken
            if ($raw2.gateway.auth.PSObject.Properties['trustedProxy']) { $raw2.gateway.auth.PSObject.Properties.Remove('trustedProxy') }
        }

        # 5. Desactivar Sandbox (Docker) correctamente
        if (-not $raw2.agents.defaults.PSObject.Properties['sandbox']) {
            $raw2.agents.defaults | Add-Member -Type NoteProperty -Name "sandbox" -Value ([PSCustomObject]@{ mode = "off" }) -Force
        } else { $raw2.agents.defaults.sandbox.mode = "off" }

        # 6. Limpieza Quirúrgica de errores anteriores
        $keysToRemove = @("rateLimit", "trustLoopback")
        foreach ($key in $keysToRemove) {
            if ($raw2.gateway.PSObject.Properties[$key]) { $raw2.gateway.PSObject.Properties.Remove($key) }
        }
        if ($raw2.gateway.PSObject.Properties['tools'] -and $raw2.gateway.tools.PSObject.Properties['sandbox']) {
            $raw2.gateway.tools.PSObject.Properties.Remove('sandbox')
        }

        # 7. Parche CORS (Tradicional)
        $rawJson = $raw2 | ConvertTo-Json -Depth 15
        if ($rawJson -notmatch "openclaw\.tolch\.com\.ar") {
            $rawJson = $rawJson -replace '"allowedOrigins"\s*:\s*\[', '"allowedOrigins": ["https://openclaw.tolch.com.ar", "wss://openclaw.tolch.com.ar", '
            Write-Host "    [ok] Parche CORS aplicado." -ForegroundColor Green
        }

        $rawJson | Set-Content $cfg -Encoding utf8
        Write-Host "    [ok] Configuracion guardada." -ForegroundColor Green
    } else {
        Write-Host "    [!] No encontre openclaw.json. Creando base..." -ForegroundColor Yellow
        # (Opcional: podrías crear un JSON inicial aquí si fuera necesario)
    }

    Write-Host ""
    Write-Host "[+] Iniciando gateway aislado..." -ForegroundColor Green
    node $openclawJs gateway
}
else {
    Write-Host "[ERROR] No se pudo encontrar openclaw.mjs en $openclawJs" -ForegroundColor Red
    Read-Host "Presiona Enter para cerrar"
}
