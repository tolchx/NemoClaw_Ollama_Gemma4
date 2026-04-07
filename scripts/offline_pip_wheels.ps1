param(
    [Parameter(Mandatory=$true, Position=0)]
    [string[]]$Packages,
    [string]$WheelsDir = "wheels",
    [switch]$InstallInSandbox,
    [string]$SandboxName = $env:SANDBOX_NAME,
    [string]$Distro = $env:WSL_DISTRO,
    [string]$User = $env:WSL_USER
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($SandboxName)) { $SandboxName = "tolch-claw" }
if ([string]::IsNullOrWhiteSpace($Distro)) { $Distro = "Ubuntu" }
if ([string]::IsNullOrWhiteSpace($User)) { $User = "tolch-claw" }

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$wheelsPath = Join-Path $repoRoot $WheelsDir
New-Item -ItemType Directory -Force -Path $wheelsPath | Out-Null

function Resolve-PythonCmd {
    if (Get-Command python -ErrorAction SilentlyContinue) { return "python" }
    if (Get-Command py -ErrorAction SilentlyContinue) { return "py -3" }
    throw "Python no está disponible en PATH (instalá Python o habilitá 'python'/'py')."
}

$pythonCmd = Resolve-PythonCmd

$pkgArgs = $Packages | ForEach-Object { $_.Trim() } | Where-Object { $_ }
if ($pkgArgs.Count -eq 0) { throw "No se recibieron paquetes." }

Push-Location $repoRoot
try {
    $downloadArgs = @(
        "-m","pip","download",
        "-d",$WheelsDir,
        "--only-binary",":all:"
    ) + $pkgArgs

    Write-Host "[info] Descargando wheels en $wheelsPath"
    & $pythonCmd @downloadArgs
    if ($LASTEXITCODE -ne 0) { throw "pip download falló (exit $LASTEXITCODE)" }

    $files = Get-ChildItem -Path $wheelsPath -File
    if ($files.Count -eq 0) { throw "No se generaron wheels en $wheelsPath" }

    $bad = @()
    foreach ($f in $files) {
        if ($f.Name -match '\.tar\.gz$' -or $f.Name -match '\.zip$') { $bad += $f.Name; continue }
        if ($f.Name -match 'win_amd64|win32|macosx|manylinux|linux_' -and $f.Name -notmatch 'py\d(\.py\d)?-none-any\.whl$') {
            $bad += $f.Name
            continue
        }
        if ($f.Name -match '\.whl$' -and $f.Name -notmatch 'py\d(\.py\d)?-none-any\.whl$') {
            $bad += $f.Name
        }
    }

    if ($bad.Count -gt 0) {
        throw ("Se descargaron artefactos no portables para el sandbox Linux (binarios/SDists). " +
               "Usá solo paquetes pure-python (py3-none-any) o descargá wheels Linux desde WSL/Linux.`n" +
               ($bad | Sort-Object | ForEach-Object { " - $_" } | Out-String))
    }

    $wheelsWsl = (& wsl.exe -d $Distro -u $User -- wslpath -a $wheelsPath).Trim()
    if ([string]::IsNullOrWhiteSpace($wheelsWsl)) { throw "No se pudo convertir WheelsDir a path WSL." }

    $wslCmd = @(
        "set -euo pipefail",
        "openshell sandbox ssh-config '$SandboxName' > /tmp/ossh",
        "chmod 600 /tmp/ossh",
        "ssh -T -F /tmp/ossh 'openshell-$SandboxName' 'mkdir -p /sandbox/wheels'",
        "scp -r -F /tmp/ossh '$wheelsWsl'/* 'openshell-$SandboxName:/sandbox/wheels/'"
    ) -join "; "

    Write-Host "[info] Copiando wheels al sandbox (/sandbox/wheels)"
    & wsl.exe -d $Distro -u $User -- bash -lc $wslCmd
    if ($LASTEXITCODE -ne 0) { throw "Copiado a sandbox falló (exit $LASTEXITCODE)" }

    if ($InstallInSandbox) {
        $pkgsJoined = ($pkgArgs -join " ")
        $installCmd = "python3 -m pip install --no-index --find-links /sandbox/wheels $pkgsJoined"
        $wslInstall = @(
            "set -euo pipefail",
            "openshell sandbox ssh-config '$SandboxName' > /tmp/ossh",
            "chmod 600 /tmp/ossh",
            "ssh -T -F /tmp/ossh 'openshell-$SandboxName' '$installCmd'"
        ) -join "; "

        Write-Host "[info] Instalando offline dentro del sandbox"
        & wsl.exe -d $Distro -u $User -- bash -lc $wslInstall
        if ($LASTEXITCODE -ne 0) { throw "Instalación offline falló (exit $LASTEXITCODE)" }
    }

    Write-Host "[ok] Offline wheels listos."
    Write-Host "      Sandbox: $SandboxName"
    Write-Host "      Wheels:  $wheelsPath"
    if (-not $InstallInSandbox) {
        Write-Host ""
        Write-Host "Siguiente paso (en el sandbox):"
        Write-Host "  python3 -m pip install --no-index --find-links /sandbox/wheels $($pkgArgs -join ' ')"
    }
} finally {
    Pop-Location
}
