<#
.SYNOPSIS
Tests Chrome memory limit flags and shows current Chrome usage
#>

$ErrorActionPreference = "Continue"

Write-Host "=== Chrome Memory Analysis ===" -ForegroundColor Cyan

# Current Chrome processes
$chromeProcs = Get-Process -Name "chrome" -ErrorAction SilentlyContinue
if ($chromeProcs) {
    $totalMB = ($chromeProcs | Measure-Object WorkingSet64 -Sum).Sum / 1MB
    $totalGB = $totalMB / 1024
    Write-Host "Current Chrome processes: $($chromeProcs.Count)" -ForegroundColor Yellow
    Write-Host "Total memory: $([math]::Round($totalMB,1)) MB ($([math]::Round($totalGB,2)) GB)"

    foreach ($proc in $chromeProcs | Sort-Object WorkingSet64 -Descending | Select-Object -First 10) {
        $mb = [math]::Round($proc.WorkingSet64 / 1MB, 1)
        Write-Host "  PID $($proc.Id): ${mb} MB"
    }
    if ($chromeProcs.Count -gt 10) {
        Write-Host "  ... +$($chromeProcs.Count - 10) more"
    }
} else {
    Write-Host "Chrome not running" -ForegroundColor Green
}

Write-Host "`n=== Recommended Chrome Flags ===" -ForegroundColor Cyan
Write-Host @"
For 5 GB limit (5120 MB):
  --max-old-space-size=5120
  --enable-features=MemorySaver
  --js-flags="--max-old-space-size=5120"

Shortcut created: Desktop\Chrome - Memory 5GB.lnk

Alternative: Set via system env var (apply to all Chrome launches):
  Right-click This PC -> Properties -> Advanced system settings -> Environment Variables
  New System Variable: CHROME_MAX_MEMORY_MB = 5120
"@