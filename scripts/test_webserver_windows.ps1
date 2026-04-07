param(
    [string]$BaseUrl = "http://localhost:3005"
)

$ErrorActionPreference = "Stop"

function Assert-Ok {
    param(
        [Parameter(Mandatory=$true)][string]$Url
    )

    $response = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 10
    if ($response.StatusCode -ne 200) {
        throw "HTTP $($response.StatusCode) for $Url"
    }
    Write-Host "[ok] $Url -> HTTP $($response.StatusCode)"
}

Write-Host "== OpenClaw WebServer Windows Test =="
Write-Host "BaseUrl: $BaseUrl"

Assert-Ok -Url "$BaseUrl/health"
Assert-Ok -Url "$BaseUrl/"

Write-Host "[ok] Conectividad verificada desde Windows."
