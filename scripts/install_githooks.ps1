$ErrorActionPreference = "Stop"

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "git no está disponible en PATH."
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Push-Location $repoRoot
try {
    & git config core.hooksPath ".githooks"
    if ($LASTEXITCODE -ne 0) { throw "git config falló" }
    Write-Host "[ok] Hooks instalados: core.hooksPath=.githooks"
} finally {
    Pop-Location
}
