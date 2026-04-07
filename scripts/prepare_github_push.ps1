param(
    [string]$Remote = "public",
    [string]$Branch = "main",
    [switch]$Apply
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "git no está disponible en PATH."
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Push-Location $repoRoot
try {
    $isRepo = (& git rev-parse --is-inside-work-tree 2>$null).Trim()
    if ($isRepo -ne "true") { throw "No es un repo git: $repoRoot" }

    $allow = @(
        ".gitignore",
        "README.md",
        "CHANGELOG.md",
        "PROJECT.md",
        "REQUIREMENTS.md",
        "ROADMAP.md",
        "STATE.md",
        "OPENCLAW_SETUP_GUIDE.md",
        "iniciar_nemoclaw.ps1",
        "iniciar_nemoclaw.bat",
        "nemoclaw_setup.ps1",
        "Unified_Service_Launcher.ps1",
        "sandbox_policy_ollama.yaml",
        "sandbox_payload",
        "docs",
        "scripts",
        "dashboard",
        ".githooks"
    )

    Write-Host "[info] Repo: $repoRoot"
    Write-Host "[info] Remote: $Remote"
    Write-Host "[info] Branch destino: $Branch"
    Write-Host ""
    Write-Host "[info] Allowlist (lo único que se stagea):"
    $allow | ForEach-Object { Write-Host "  - $_" }
    Write-Host ""

    if (-not $Apply) {
        Write-Host "[dry-run] No se aplicaron cambios. Para aplicar:"
        Write-Host "  powershell -ExecutionPolicy Bypass -File .\\scripts\\prepare_github_push.ps1 -Apply"
        Write-Host ""
        Write-Host "[siguiente] Luego hacé:"
        Write-Host "  git commit -m \"Initial minimal backup\"  (o --amend si ya existe un commit)"
        Write-Host "  git branch -M $Branch"
        Write-Host "  git push -u $Remote $Branch"
        exit 0
    }

    Write-Host "[apply] Limpiando index (unstage de todo lo que esté agregado)..."
    & git reset --mixed | Out-Null
    & git rm -r --cached -f . --ignore-unmatch | Out-Null

    Write-Host "[apply] Agregando allowlist..."
    foreach ($p in $allow) {
        if (Test-Path $p) {
            & git add $p
        }
    }

    Write-Host ""
    Write-Host "[ok] Stage preparado. Estado:"
    & git status --porcelain=v1

    Write-Host ""
    Write-Host "[siguiente] Crear commit y pushear:"
    $hasHead = $true
    try { & git rev-parse --verify HEAD 1>$null 2>$null } catch { $hasHead = $false }
    if ($hasHead) {
        Write-Host "  git commit --amend --no-edit"
        Write-Host "  git push -u $Remote $Branch --force-with-lease"
    } else {
        Write-Host "  git commit -m \"Initial minimal backup\""
        Write-Host "  git push -u $Remote $Branch"
    }
    Write-Host "  git branch -M $Branch"
} finally {
    Pop-Location
}
