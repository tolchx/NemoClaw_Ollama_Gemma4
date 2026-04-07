$ErrorActionPreference = "Stop"

function Copy-ItemSafe {
    param(
        [Parameter(Mandatory=$true)][string]$Source,
        [Parameter(Mandatory=$true)][string]$Destination
    )
    $dstDir = Split-Path -Parent $Destination
    if (-not (Test-Path $dstDir)) { New-Item -ItemType Directory -Force -Path $dstDir | Out-Null }
    Copy-Item -Force -Recurse -Path $Source -Destination $Destination
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$outDir = Join-Path $repoRoot "backup_repo"

if (Test-Path $outDir) { Remove-Item -Recurse -Force $outDir }
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$include = @(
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
    "docs",
    "scripts",
    "dashboard",
    "sandbox_payload",
    ".githooks"
)

Push-Location $repoRoot
try {
    foreach ($item in $include) {
        if (Test-Path $item) {
            Copy-ItemSafe -Source $item -Destination (Join-Path $outDir $item)
        }
    }
} finally {
    Pop-Location
}

Write-Host "[ok] Backup mínimo exportado en: $outDir"
Write-Host "Siguiente paso (manual): inicializar git dentro de backup_repo y pushear a un repo nuevo si querés una copia minimal."
