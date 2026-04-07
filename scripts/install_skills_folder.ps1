param(
    [string]$SkillsDir = "skills",
    [string]$SandboxName = $env:SANDBOX_NAME,
    [string]$Distro = $env:WSL_DISTRO,
    [string]$User = $env:WSL_USER,
    [switch]$InstallMissingBins
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($SandboxName)) { $SandboxName = "tolch-claw" }
if ([string]::IsNullOrWhiteSpace($Distro)) { $Distro = "Ubuntu" }
if ([string]::IsNullOrWhiteSpace($User)) { $User = "tolch-claw" }

if (-not $InstallMissingBins.IsPresent) { $InstallMissingBins = $true }

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$skillsPath = Join-Path $repoRoot $SkillsDir
if (-not (Test-Path $skillsPath)) { throw "No existe la carpeta: $skillsPath" }

$installSkill = Join-Path $repoRoot "scripts\\install_skill_zip.ps1"
$installNpmGlobal = Join-Path $repoRoot "scripts\\install_npm_global_in_sandbox.ps1"
$installersPath = Join-Path $repoRoot "scripts\\skill_bin_installers.json"

if (-not (Test-Path $installersPath)) { throw "Falta: $installersPath" }
$installers = Get-Content $installersPath -Raw | ConvertFrom-Json

$zips = Get-ChildItem -Path $skillsPath -Filter "*.zip" -File -Recurse |
    Where-Object { $_.FullName -notmatch "\\skills\\instaled\\" } |
    Sort-Object FullName
if ($zips.Count -eq 0) {
    Write-Host "[info] No hay zips en $skillsPath"
    exit 0
}

foreach ($zip in $zips) {
    Write-Host "[info] Instalando skill zip: $($zip.Name)"
    & powershell -NoProfile -ExecutionPolicy Bypass -File $installSkill -ZipPath $zip.FullName -SandboxName $SandboxName -Distro $Distro -User $User
    if ($LASTEXITCODE -ne 0) { throw "Falló instalación de skill: $($zip.FullName)" }
}

if (-not $InstallMissingBins) {
    Write-Host "[ok] Skills instalados. Saltando instalación de binarios (InstallMissingBins=0)."
    exit 0
}

$wslCheck = "set -euo pipefail; openshell sandbox ssh-config '$SandboxName' > /tmp/ossh && chmod 600 /tmp/ossh; " +
            "ssh -T -F /tmp/ossh 'openshell-$SandboxName' 'NODE_NO_WARNINGS=1 openclaw skills check --json'"
$raw = & wsl.exe -d $Distro -u $User -- bash -lc $wslCheck
if ($LASTEXITCODE -ne 0) { throw "No se pudo ejecutar openclaw skills check (exit $LASTEXITCODE)" }

try {
    $check = $raw | ConvertFrom-Json
} catch {
    throw "No se pudo parsear JSON de 'openclaw skills check --json'. Output:`n$raw"
}

$missingBins = New-Object System.Collections.Generic.HashSet[string]
foreach ($s in $check.skills) {
    foreach ($b in $s.missing.bins) { [void]$missingBins.Add([string]$b) }
}

if ($missingBins.Count -eq 0) {
    Write-Host "[ok] No hay binarios faltantes."
    exit 0
}

Write-Host "[info] Binarios faltantes detectados:"
$missingBins | Sort-Object | ForEach-Object { Write-Host "  - $_" }

$updated = $false
foreach ($bin in ($missingBins | Sort-Object)) {
    if ($installers.bins.PSObject.Properties.Name -notcontains $bin) {
        $installers.bins | Add-Member -NotePropertyName $bin -NotePropertyValue ([pscustomobject]@{ kind = "manual" })
        $updated = $true
    }
}

if ($updated) {
    $json = $installers | ConvertTo-Json -Depth 10
    Set-Content -Path $installersPath -Value $json -Encoding UTF8
    Write-Host "[info] skill_bin_installers.json actualizado con stubs (kind=manual) para bins faltantes."
}

foreach ($bin in ($missingBins | Sort-Object)) {
    $spec = $null
    if ($installers.bins.PSObject.Properties.Name -contains $bin) {
        $spec = $installers.bins.$bin
    }

    if (-not $spec) {
        Write-Host "[warn] No hay instalador definido para binario: $bin"
        continue
    }

    if ($spec.kind -eq "npm_global") {
        Write-Host "[info] Instalando (npm global): $($spec.package) ($bin)"
        & powershell -NoProfile -ExecutionPolicy Bypass -File $installNpmGlobal -Package $spec.package -Bin $bin -SandboxName $SandboxName -Distro $Distro -User $User
        if ($LASTEXITCODE -ne 0) { throw "Falló instalación npm global para $bin" }
        continue
    }

    Write-Host "[warn] kind no soportado en skill_bin_installers.json para ${bin}: $($spec.kind)"
}

Write-Host "[info] Revalidando skills..."
$raw2 = & wsl.exe -d $Distro -u $User -- bash -lc $wslCheck
if ($LASTEXITCODE -ne 0) { throw "Revalidación falló (exit $LASTEXITCODE)" }

Write-Host "[ok] Instalación completada."
