
# read_memory.ps1 - Ejecutar como openclaw_local
# Lee los archivos de memoria y los copia a una ubicacion compartida

$workspacePath = "$env:USERPROFILE\.openclaw\workspace"
$memoryFile = "$workspacePath\MEMORY.md"
$memoryDailyDir = "$workspacePath\memory"

# Destino compartido donde Tolch tiene acceso
$outputDir = "C:\ProgramData\OpenClaw\memory_export"
New-Item -ItemType Directory -Path $outputDir -Force | Out-Null

# Copiar MEMORY.md principal
if (Test-Path $memoryFile) {
    Copy-Item $memoryFile "$outputDir\MEMORY.md" -Force
    Write-Host "[+] MEMORY.md principal copiado." -ForegroundColor Green
    Get-Content $memoryFile
}
else {
    Write-Host "[!] No existe MEMORY.md en $memoryFile" -ForegroundColor Yellow
}

# Copiar archivos de memoria diaria
if (Test-Path $memoryDailyDir) {
    Write-Host "`n[+] Archivos de memoria diaria:" -ForegroundColor Cyan
    $dailyFiles = Get-ChildItem $memoryDailyDir -Filter "*.md" | Sort-Object Name
    foreach ($f in $dailyFiles) {
        Copy-Item $f.FullName "$outputDir\daily_$($f.Name)" -Force
        Write-Host "  -> $($f.Name):"
        Get-Content $f.FullName
        Write-Host ""
    }
}
else {
    Write-Host "[!] No existe carpeta 'memory' en el workspace." -ForegroundColor Yellow
}

Write-Host "`n[+] Todo exportado a: $outputDir" -ForegroundColor Green
