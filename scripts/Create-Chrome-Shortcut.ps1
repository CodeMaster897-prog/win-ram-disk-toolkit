<#
.SYNOPSIS
    Creates a Desktop shortcut that launches Chrome with a V8 heap cap and Memory Saver.

.DESCRIPTION
    Chrome's renderer processes each get their own V8 heap. --max-old-space-size
    caps that heap per process, and --enable-features=MemorySaver lets Chrome
    discard inactive tabs. Neither is a hard ceiling on Chrome's total footprint,
    because the cap is per renderer and Chrome spawns many - treat this as
    pressure relief, not a quota.

    On an 8 GB machine, 2048 is a meaningful cap. 5120 is close to no cap at all.

.PARAMETER HeapMB
    Per-renderer V8 heap cap in MB. Default 2048.

.PARAMETER Name
    Shortcut filename (without .lnk). Defaults to "Chrome - Memory Limited".

.PARAMETER Destination
    Where to write the shortcut. Defaults to the Desktop.

.EXAMPLE
    .\Create-Chrome-Shortcut.ps1
    2 GB cap, shortcut named "Chrome - Memory Limited".

.EXAMPLE
    .\Create-Chrome-Shortcut.ps1 -HeapMB 5120 -Name "Chrome - 5GB"
#>

[CmdletBinding()]
param(
    [ValidateRange(256, 32768)]
    [int] $HeapMB = 2048,

    [string] $Name,

    [string] $Destination = [Environment]::GetFolderPath('Desktop')
)

$ErrorActionPreference = 'Stop'

if (-not $Name) {
    $Name = if ($HeapMB -eq 2048) { 'Chrome - Memory Limited' } else { "Chrome - ${HeapMB}MB" }
}

$candidates = @(
    (Join-Path $env:ProgramFiles        'Google\Chrome\Application\chrome.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'Google\Chrome\Application\chrome.exe'),
    (Join-Path $env:LOCALAPPDATA        'Google\Chrome\Application\chrome.exe')
)
$chrome = $candidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1

if (-not $chrome) {
    Write-Host 'Chrome was not found in any of these locations:' -ForegroundColor Red
    $candidates | ForEach-Object { Write-Host "  $_" -ForegroundColor Gray }
    exit 1
}

# Inner quotes around the --js-flags value are escaped with a backtick, which is
# PowerShell's escape character inside a double-quoted string. A backslash does
# not escape anything here and is a parse error.
$arguments = '--max-old-space-size={0} --enable-features=MemorySaver --js-flags="--max-old-space-size={0}"' -f $HeapMB

$linkPath = Join-Path $Destination "$Name.lnk"
$shell    = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut($linkPath)

$shortcut.TargetPath       = $chrome
$shortcut.Arguments        = $arguments
$shortcut.WorkingDirectory = Split-Path -Parent $chrome
$shortcut.Description      = "Chrome with a ${HeapMB} MB per-renderer heap cap and Memory Saver"
$shortcut.IconLocation     = "$chrome,0"
$shortcut.Save()

Write-Host ("Created: {0}" -f $linkPath) -ForegroundColor Green
Write-Host ("Target : {0}" -f $chrome)
Write-Host ("Args   : {0}" -f $arguments)

if ($HeapMB -ge 4096) {
    Write-Host ''
    Write-Host ("A {0} MB cap is close to no cap on a machine with 8 GB or less." -f $HeapMB) -ForegroundColor Yellow
}
