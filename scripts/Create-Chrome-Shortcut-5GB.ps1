# Creates a Chrome shortcut with 5 GB memory limit
$ErrorActionPreference = "Stop"

$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut("$env:USERPROFILE\Desktop\Chrome - Memory 5GB.lnk")

$shortcut.TargetPath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
$shortcut.Arguments = "--max-old-space-size=5120 --enable-features=MemorySaver --js-flags=\"--max-old-space-size=5120\""
$shortcut.WorkingDirectory = "C:\Program Files\Google\Chrome\Application\"
$shortcut.Description = "Chrome with 5 GB memory limit"
$shortcut.IconLocation = "C:\Program Files\Google\Chrome\Application\chrome.exe,0"

$shortcut.Save()
Write-Host "Shortcut created: $env:USERPROFILE\Desktop\Chrome - Memory 5GB.lnk"
Write-Host "Chrome memory limit: 5 GB (5120 MB)"