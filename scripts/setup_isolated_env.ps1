# Definir variables e IDs (SIDs) para compatibilidad con cualquier idioma
$userName = "openclaw_local"
$workDir = "C:\OpenClaw"
$modelsDir = "C:\OpenClaw\Models"    # Directorio compartido de modelos de Ollama
$modelName = "qwen3.5:27b"          # Modelo a usar con OpenClaw

# SIDs de Windows
$sidUsers = "S-1-5-32-545"        # Grupo de Usuarios (Users/Usuarios)
$sidAdmins = "S-1-5-32-544"       # Grupo de Administradores
$sidSystem = "S-1-5-18"           # Sistema (SYSTEM)

Write-Host "--- Configurando entorno aislado para OpenClaw ---" -ForegroundColor Cyan

# 1. Crear el usuario si no existe
if (-not (Get-LocalUser -Name $userName -ErrorAction SilentlyContinue)) {
    Write-Host "[+] Creando usuario: $userName"
    $password = Read-Host -AsSecureString "Introduce una contraseña para el nuevo usuario"
    New-LocalUser -Name $userName -Password $password -FullName "OpenClaw Isolated User" -Description "Usuario para ejecución segura de OpenClaw"
    
    # Obtener el nombre localizado del grupo de usuarios usando el SID
    $groupUsers = (New-Object System.Security.Principal.SecurityIdentifier($sidUsers)).Translate([System.Security.Principal.NTAccount]).Value
    Add-LocalGroupMember -Group $groupUsers -Member $userName
}
else {
    Write-Host "[!] El usuario $userName ya existe."
}

# 2. Crear el directorio de trabajo
if (-not (Test-Path $workDir)) {
    Write-Host "[+] Creando directorio: $workDir"
    New-Item -ItemType Directory -Path $workDir | Out-Null
}

# 3. Copiar Ollama al entorno aislado (para que sea accesible)
$ollamaSrc = "C:\Users\Tolch\AppData\Local\Programs\Ollama"
$ollamaDest = Join-Path $workDir "Ollama"

if (Test-Path $ollamaSrc) {
    Write-Host "[+] Copiando Ollama a $ollamaDest para acceso aislado..."
    if (-not (Test-Path $ollamaDest)) {
        New-Item -ItemType Directory -Path $ollamaDest | Out-Null
    }
    Copy-Item -Path "$ollamaSrc\*" -Destination $ollamaDest -Recurse -Force
}
else {
    Write-Host "[!] No se encontró la instalación de Ollama en $ollamaSrc" -ForegroundColor Yellow
}

# 3b. Configurar directorio compartido de modelos de Ollama
Write-Host "[+] Configurando directorio de modelos en $modelsDir"
if (-not (Test-Path $modelsDir)) {
    New-Item -ItemType Directory -Path $modelsDir | Out-Null
}

# Copiar (o sincronizar) modelos desde la carpeta del usuario actual al directorio compartido
$srcModels = "$env:USERPROFILE\.ollama\models"
if (Test-Path $srcModels) {
    Write-Host "[+] Copiando modelos de Ollama a $modelsDir (puede tardar unos minutos)..."
    robocopy $srcModels $modelsDir /E /NP /NFL /NDL /NJH /NJS | Out-Null
    Write-Host "[+] Modelos copiados correctamente."
}
else {
    Write-Host "[!] No se encontraron modelos en $srcModels" -ForegroundColor Yellow
}

# Establecer OLLAMA_MODELS como variable de entorno de sistema (todos los usuarios la ven)
Write-Host "[+] Configurando variable de entorno de sistema OLLAMA_MODELS=$modelsDir"
[System.Environment]::SetEnvironmentVariable("OLLAMA_MODELS", $modelsDir, "Machine")

# Dar al usuario aislado permisos de lectura y ejecucion sobre el directorio de modelos
Write-Host "[+] Concediendo permisos de lectura sobre $modelsDir a $userName"
$userSid = (Get-LocalUser -Name $userName).SID
$aclModels = Get-Acl $modelsDir
$ruleModels = New-Object System.Security.AccessControl.FileSystemAccessRule(
    $userSid,
    "ReadAndExecute",
    "ContainerInherit, ObjectInherit",
    "None",
    "Allow"
)
$aclModels.AddAccessRule($ruleModels)
Set-Acl $modelsDir $aclModels

# 4. Configurar Permisos (ACL)
Write-Host "[+] Configurando permisos restrictivos en $workDir"

# Resetear permisos para evitar el error de "Non-canonical ACL"
& icacls.exe $workDir /reset /t /c /q | Out-Null

# Crear un nuevo objeto ACL limpio
$acl = New-Object System.Security.AccessControl.DirectorySecurity

# Deshabilitar la herencia (sin copiar permisos existentes para empezar de cero)
$acl.SetAccessRuleProtection($true, $false)

# Función para añadir regla
function Add-Rule($sid, $rights, $type) {
    $id = New-Object System.Security.Principal.SecurityIdentifier($sid)
    $rule = New-Object System.Security.AccessControl.FileSystemAccessRule($id, $rights, "ContainerInherit, ObjectInherit", "None", $type)
    $acl.AddAccessRule($rule)
}

# Añadir permisos fundamentales
Add-Rule $sidSystem "FullControl" "Allow"
Add-Rule $sidAdmins "FullControl" "Allow"
Add-Rule (Get-LocalUser -Name $userName).SID "FullControl" "Allow"

# Aplicar el ACL
Set-Acl $workDir $acl

Write-Host "--- Configuración completada ---" -ForegroundColor Green
Write-Host "Directorio: $workDir (Solo accesible por $userName, Administradores y SYSTEM)"
Write-Host "Usuario: $userName"
Write-Host ""
Write-Host "Siguientes pasos sugeridos:"
Write-Host "1. Abre una terminal como el nuevo usuario: runas /user:$userName powershell"
Write-Host "2. Lanza OpenClaw directamente usando el .bat:"
Write-Host "   Launch_OpenClaw.bat"
Write-Host "   (El sistema usará automaticamente el modelo $modelName)"
Write-Host ""
Write-Host "O manualmente:"
Write-Host "   runas /user:$userName \"powershell -NoExit -Command { `$env:OLLAMA_MODELS='$modelsDir'; openclaw gateway --model $modelName }\""
