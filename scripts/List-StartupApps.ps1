<#
.SYNOPSIS
Lists all startup applications from multiple sources
.DESCRIPTION
Checks Registry (HKCU/HKLM Run, RunOnce), Startup folders, Task Scheduler, and Services
#>

$ErrorActionPreference = "Continue"

Write-Host "=== STARTUP APPLICATIONS ===" -ForegroundColor Cyan
Write-Host ""

# 1. Registry Run keys
$runKeys = @(
    "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run",
    "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run",
    "HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce",
    "HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce",
    "HKCU:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Run",
    "HKLM:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Run"
)

Write-Host "--- Registry Run Keys ---" -ForegroundColor Yellow
foreach ($key in $runKeys) {
    if (Test-Path $key) {
        $items = Get-ItemProperty $key
        foreach ($prop in $items.PSObject.Properties) {
            if ($prop.Name -notmatch '^PS') {
                Write-Host "  [$key] $($prop.Name) = $($prop.Value)"
            }
        }
    }
}

# 2. Startup folders
Write-Host "`n--- Startup Folders ---" -ForegroundColor Yellow
$startupFolders = @(
    "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup",
    "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Startup"
)
foreach ($folder in $startupFolders) {
    if (Test-Path $folder) {
        Get-ChildItem $folder -File -ErrorAction SilentlyContinue | ForEach-Object {
            Write-Host "  [$folder] $($_.Name) -> $($_.Target.FullName)"
        }
    }
}

# 3. Task Scheduler (Logon tasks)
Write-Host "`n--- Task Scheduler (Logon) ---" -ForegroundColor Yellow
$tasks = Get-ScheduledTask | Where-Object { $_.Triggers.TriggerType -eq 'Logon' -or $_.Triggers.TriggerType -eq 'AtLogon' } | Sort-Object TaskName
foreach ($task in $tasks) {
    $state = $task.State
    $actions = ($task.Actions | ForEach-Object { $_.Execute + " " + $_.Arguments }) -join " "
    Write-Host "  [$state] $($task.TaskName) -> $actions"
}

# 4. Services (Auto-start)
Write-Host "`n--- Services (Auto-start, non-Microsoft) ---" -ForegroundColor Yellow
$services = Get-Service | Where-Object { $_.StartType -eq 'Automatic' -and $_.Status -eq 'Running' } | Sort-Object DisplayName
foreach ($svc in $services) {
    if ($svc.DisplayName -notmatch 'Microsoft|Windows|Intel|AMD|NVIDIA|Realtek|Synaptics|Elan|Dell|HP|Lenovo') {
        Write-Host "  [Running] $($svc.DisplayName) ($($svc.Name))"
    }
}