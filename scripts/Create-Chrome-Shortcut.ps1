# Creates a Chrome shortcut with memory limits on Desktop
$ErrorActionPreference = "Stop"

$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut("$env:USERPROFILE\Desktop\Chrome - Memory Limited.lnk")

$shortcut.TargetPath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
$shortcut.Arguments = "--max-old-space-size=2048 --enable-features=MemorySaver --js-flags=`"--max-old-space-size=2048`""
$shortcut.WorkingDirectory = "C:\Program Files\Google\Chrome\Application\"
$shortcut.Description = "Chrome with 2 GB memory limit + Memory Saver"
$shortcut.IconLocation = "C:\Program Files\Google\Chrome\Application\chrome.exe,0"

$shortcut.Save()
Write-Host "Shortcut created: $env:USERPROFILE\Desktop\Chrome - Memory Limited.lnk"