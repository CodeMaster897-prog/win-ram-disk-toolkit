# Creates a shortcut on Desktop with Shift+L hotkey to kill non-system apps
# Note: Windows only supports Ctrl+Alt+<key> for shortcut hotkeys, not Shift+<key>
# Workaround: Use Ctrl+Alt+L or compile the .ahk file

$ErrorActionPreference = "Stop"

$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut("$env:USERPROFILE\Desktop\Kill Non-System Apps.lnk")

$shortcut.TargetPath = "powershell.exe"
$shortcut.Arguments = "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$env:USERPROFILE\Kill-NonSystemApps.ps1`""
$shortcut.WorkingDirectory = "$env:USERPROFILE"
$shortcut.Description = "Kill non-system apps (Ctrl+Alt+L)"
$shortcut.Hotkey = "Ctrl+Alt+L"  # Windows only supports Ctrl+Alt+<key>
$shortcut.IconLocation = "C:\Windows\System32\imageres.dll,78"

$shortcut.Save()
Write-Host "Shortcut created: $env:USERPROFILE\Desktop\Kill Non-System Apps.lnk"
Write-Host "Hotkey: Ctrl+Alt+L (Windows limitation: only Ctrl+Alt+<key> works)"
Write-Host ""
Write-Host "For Shift+L specifically, use the AutoHotkey script:"
Write-Host "  1. Install AutoHotkey: https://autohotkey.com"
Write-Host "  2. Double-click: $env:USERPROFILE\Kill-NonSystemApps-Hotkey.ahk"
Write-Host "  3. Press Shift+L to trigger"