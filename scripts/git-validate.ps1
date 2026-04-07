param(
    [ValidateSet("pre-commit","pre-push")]
    [string]$Mode = "pre-commit",
    [string]$Range = ""
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "git no está disponible en PATH."
}

function Test-AllowedPath {
    param([Parameter(Mandatory=$true)][string]$Path)

    $p = $Path.Replace("\","/").TrimStart("./")
    if ($p -match '^(docs|scripts|dashboard|sandbox_payload|\.githooks)/') { return $true }
    $allowed = @(
        ".gitignore","README.md","CHANGELOG.md","PROJECT.md","REQUIREMENTS.md","ROADMAP.md","STATE.md","OPENCLAW_SETUP_GUIDE.md",
        "iniciar_nemoclaw.ps1","iniciar_nemoclaw.bat","nemoclaw_setup.ps1","Unified_Service_Launcher.ps1",
        "sandbox_policy_ollama.yaml"
    )
    return $allowed -contains $p
}

function Test-ForbiddenPath {
    param([Parameter(Mandatory=$true)][string]$Path)

    $p = $Path.Replace("\","/").TrimStart("./")
    $forbiddenPatterns = @(
        '^\.env(\..*)?$',
        '/\.env(\..*)?$',
        '\.secret$',
        '^totp\.secret$',
        '/\.nemoclaw_env(\..*)?$',
        '/\.nemoclaw_logs(/|$)',
        '(^|/)node_modules(/|$)',
        '(^|/)__pycache__(/|$)',
        '(^|/)\.venv(/|$)',
        '(^|/)venv(/|$)',
        '\.log$',
        '\.(exe|msi|zip|7z|tar|gz|tgz|rar)$',
        '(^|/)archivos_temporales(/|$)',
        '(^|/)everything-claude-code(/|$)',
        '(^|/)\.planning(/|$)',
        '(^|/)\.agents(/|$)',
        '(^|/)archivo(/|$)'
    )
    foreach ($pat in $forbiddenPatterns) {
        if ($p -match $pat) { return $true }
    }
    return $false
}

function Get-FilesToCheck {
    if ($Mode -eq "pre-commit") {
        return & git diff --cached --name-only --diff-filter=ACMR
    }
    if ([string]::IsNullOrWhiteSpace($Range)) {
        throw "Para pre-push, proveé -Range <remote_sha..local_sha> (o deja el hook bash manejarlo)."
    }
    return & git diff --name-only $Range
}

$files = @(Get-FilesToCheck | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$blocked = @()
foreach ($f in $files) {
    if (Test-ForbiddenPath $f) { $blocked += $f; continue }
    if (-not (Test-AllowedPath $f)) { $blocked += $f }
}

if ($blocked.Count -gt 0) {
    Write-Error ("Archivos fuera del backup mínimo (bloqueado):`n" + ($blocked | Sort-Object | ForEach-Object { " - $_" } | Out-String))
}

if ($Mode -eq "pre-commit") {
    $diff = & git diff --cached -U0
    if ($diff -match '(?i)TELEGRAM_BOT_TOKEN=|NVIDIA_API_KEY=|OPENAI_API_KEY=|nvapi-|bot\d+:[A-Za-z0-9_-]{30,}') {
        throw "Se detectaron posibles secretos en el diff staged. Moverlos a ~/.nemoclaw_env (WSL) o .env (ignorado)."
    }
}

Write-Host "[ok] Validación git ($Mode) OK"
