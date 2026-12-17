<#
.SYNOPSIS
    Creates Desktop shortcuts for the picker UI and the one-shot kill script.

.DESCRIPTION
    Makes two shortcuts:
      "RAM Optimizer.lnk"          -> the picker UI       (Ctrl+Alt+R)
      "Kill Non-System Apps.lnk"   -> the kill script      (Ctrl+Alt+L)

    Windows .lnk hotkeys only support Ctrl+Alt+<key>. A bare Shift+L needs
    AutoHotkey - see hotkeys\Kill-NonSystemApps-Hotkey.ahk.

.PARAMETER Destination
    Where to put the shortcuts. Defaults to the Desktop.
#>

[CmdletBinding()]
param(
    [string] $Destination = [Environment]::GetFolderPath('Desktop')
)

$ErrorActionPreference = 'Stop'

$guiScript  = Join-Path $PSScriptRoot 'Optimize-RAM-GUI.ps1'
$killScript = Join-Path $PSScriptRoot 'Kill-NonSystemApps.ps1'

foreach ($s in @($guiScript, $killScript)) {
    if (-not (Test-Path $s)) { throw "Cannot find $s" }
}

$shell = New-Object -ComObject WScript.Shell

function New-ToolkitShortcut {
    param(
        [string] $Name,
        [string] $ScriptPath,
        [string] $Hotkey,
        [string] $Description,
        [string] $IconLocation,
        [switch] $Sta
    )

    $linkPath = Join-Path $Destination "$Name.lnk"
    $sc = $shell.CreateShortcut($linkPath)

    $staFlag = if ($Sta) { '-STA ' } else { '' }
    $sc.TargetPath       = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $sc.Arguments        = '{0}-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{1}"' -f $staFlag, $ScriptPath
    $sc.WorkingDirectory = $PSScriptRoot
    $sc.Description      = $Description
    $sc.Hotkey           = $Hotkey
    $sc.IconLocation     = $IconLocation
    $sc.Save()

    Write-Host ("Created: {0}   [{1}]" -f $linkPath, $Hotkey) -ForegroundColor Green
}

New-ToolkitShortcut -Name 'RAM Optimizer' -ScriptPath $guiScript -Hotkey 'Ctrl+Alt+R' `
    -Description 'Pick which apps to close to free RAM' `
    -IconLocation 'C:\Windows\System32\imageres.dll,109' -Sta

New-ToolkitShortcut -Name 'Kill Non-System Apps' -ScriptPath $killScript -Hotkey 'Ctrl+Alt+L' `
    -Description 'Force-close memory-hungry apps (no prompt)' `
    -IconLocation 'C:\Windows\System32\imageres.dll,78'

Write-Host ''
Write-Host 'For a bare Shift+L instead of Ctrl+Alt+L:' -ForegroundColor Gray
Write-Host '  1. Install AutoHotkey v1  (https://autohotkey.com)' -ForegroundColor Gray
Write-Host ('  2. Run {0}' -f (Join-Path (Split-Path -Parent $PSScriptRoot) 'hotkeys\Kill-NonSystemApps-Hotkey.ahk')) -ForegroundColor Gray
