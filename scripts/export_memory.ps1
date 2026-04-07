# Export memory files to public location
$src = "C:\Users\openclaw_local\.openclaw\workspace\memory"
$dest = "C:\ProgramData\memory_export.txt"

$out = ""

# Check workspace MEMORY.md
$mainMem = "C:\Users\openclaw_local\.openclaw\workspace\MEMORY.md"
if (Test-Path $mainMem) {
    $out += "=== MEMORY.md ===`n"
    $out += (Get-Content $mainMem -Raw)
    $out += "`n"
}

# Check daily memory files
if (Test-Path $src) {
    foreach ($f in (Get-ChildItem $src -Filter "*.md" | Sort-Object Name)) {
        $out += "=== $($f.Name) ===`n"
        $out += (Get-Content $f.FullName -Raw)
        $out += "`n"
    }
}

# Write to shared location
$out | Out-File -FilePath $dest -Encoding UTF8 -Force
Write-Host "Done! Written to $dest"
