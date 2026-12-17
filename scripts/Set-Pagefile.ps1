# Run as Administrator to set pagefile to 4-8 GB
$ErrorActionPreference = "Stop"

# Disable auto management and set custom size
$pf = Get-CimInstance Win32_PageFileSetting -Filter "Name='C:\\pagefile.sys'"
if ($pf) {
    $pf.InitialSize = 4096
    $pf.MaximumSize = 8192
    Set-CimInstance -CimInstance $pf
    Write-Host "Pagefile set to 4096-8192 MB. Reboot required."
} else {
    Write-Host "Pagefile not found on C:"
    exit 1
}

# Verify
$pf = Get-CimInstance Win32_PageFileSetting -Filter "Name='C:\\pagefile.sys'"
Write-Host "Verified: $($pf.InitialSize)-$($pf.MaximumSize) MB"