<#
.SYNOPSIS
Removes memory limits from Steam and Epic Games Launcher
.DESCRIPTION
Deletes the IFEO registry keys created by Limit-SteamEpic.ps1
#>

$ErrorActionPreference = "Continue"

if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "ERROR: Run as Administrator" -ForegroundColor Red
    exit 1
}

$apps = @("Steam.exe", "EpicGamesLauncher.exe", "steamwebhelper.exe", "steamservice.exe", "GameOverlayUI.exe")

Write-Host "Removing IFEO memory limits..." -ForegroundColor Cyan
foreach ($app in $apps) {
    $regPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\$app"
    if (Test-Path $regPath) {
        Remove-Item -Path $regPath -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "  Removed: $app" -ForegroundColor Green
    }
}
Write-Host "Done." -ForegroundColor Cyan