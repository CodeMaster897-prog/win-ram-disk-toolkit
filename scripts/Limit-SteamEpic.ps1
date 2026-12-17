<#
.SYNOPSIS
Applies memory limits to Steam and Epic Games Launcher via Image File Execution Options (IFEO)
.DESCRIPTION
Uses Windows IFEO to set per-process memory limits. Requires Admin.
Run once, persists across reboots.
#>

$ErrorActionPreference = "Stop"

# Requires Admin
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "ERROR: Run as Administrator" -ForegroundColor Red
    exit 1
}

$limitMB = 1024  # 1 GB limit for launchers

Write-Host "Applying memory limits via IFEO..." -ForegroundColor Cyan

# Steam
$steamPath = "C:\Program Files (x86)\Steam\Steam.exe"
if (Test-Path $steamPath) {
    $regPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\Steam.exe"
    if (-not (Test-Path $regPath)) { New-Item -Path $regPath -Force | Out-Null }
    Set-ItemProperty -Path $regPath -Name "ProcessMemoryLimit" -Value ($limitMB * 1024 * 1024) -Type DWord -Force
    Write-Host "  Steam.exe limited to ${limitMB} MB" -ForegroundColor Green
} else {
    Write-Host "  Steam not found at default path" -ForegroundColor Yellow
}

# Epic Games Launcher
$epicPaths = @(
    "C:\Program Files (x86)\Epic Games\Launcher\Portal\Binaries\Win64\EpicGamesLauncher.exe",
    "C:\Program Files\Epic Games\Launcher\Portal\Binaries\Win64\EpicGamesLauncher.exe"
)
foreach ($epicPath in $epicPaths) {
    if (Test-Path $epicPath) {
        $regPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\EpicGamesLauncher.exe"
        if (-not (Test-Path $regPath)) { New-Item -Path $regPath -Force | Out-Null }
        Set-ItemProperty -Path $regPath -Name "ProcessMemoryLimit" -Value ($limitMB * 1024 * 1024) -Type DWord -Force
        Write-Host "  EpicGamesLauncher.exe limited to ${limitMB} MB" -ForegroundColor Green
        break
    }
}

# Also limit Steam's child processes (steamwebhelper, etc.)
$steamChildren = @("steamwebhelper", "steamservice", "GameOverlayUI")
foreach ($child in $steamChildren) {
    $regPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\$child.exe"
    if (-not (Test-Path $regPath)) { New-Item -Path $regPath -Force | Out-Null }
    Set-ItemProperty -Path $regPath -Name "ProcessMemoryLimit" -Value (512 * 1024 * 1024) -Type DWord -Force
    Write-Host "  $child.exe limited to 512 MB" -ForegroundColor Green
}

Write-Host "`nDone. Limits apply on next launch." -ForegroundColor Cyan
Write-Host "To remove: Run Remove-SteamEpicLimits.ps1 as Admin" -ForegroundColor Gray