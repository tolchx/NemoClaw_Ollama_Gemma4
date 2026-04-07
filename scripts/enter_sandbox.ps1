param(
    [string]$SandboxName = $env:SANDBOX_NAME,
    [string]$Distro = $env:WSL_DISTRO,
    [string]$User = $env:WSL_USER
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($SandboxName)) { $SandboxName = "tolch-claw" }
if ([string]::IsNullOrWhiteSpace($Distro)) { $Distro = "Ubuntu" }
if ([string]::IsNullOrWhiteSpace($User)) { $User = "tolch-claw" }

$cmd = "set -euo pipefail; openshell sandbox ssh-config '$SandboxName' > /tmp/ossh; chmod 600 /tmp/ossh; exec ssh -tt -F /tmp/ossh 'openshell-$SandboxName' bash"

& wsl.exe -d $Distro -u $User -- bash -lc $cmd
if ($LASTEXITCODE -ne 0) {
    throw "No se pudo entrar al sandbox (exit $LASTEXITCODE)."
}
