<#
.SYNOPSIS
    Builds RAM-Optimizer.exe from the picker UI script.

.DESCRIPTION
    Wraps scripts\Optimize-RAM-GUI.ps1 into a standalone .exe using the ps2exe
    module, so the picker can be launched by double-click or pinned to the
    taskbar without a visible console window.

    The .exe is a self-extracting PowerShell host, not a compiled binary - it
    still needs PowerShell on the machine, and some antivirus products flag
    ps2exe output. The .cmd launcher in the repo root does the same job with no
    build step if you would rather skip this.

.PARAMETER OutputPath
    Where to write the .exe. Defaults to the repo root.

.EXAMPLE
    .\scripts\Build-Exe.ps1
#>

[CmdletBinding()]
param(
    [string] $OutputPath
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$source   = Join-Path $PSScriptRoot 'Optimize-RAM-GUI.ps1'
if (-not $OutputPath) { $OutputPath = Join-Path $repoRoot 'RAM-Optimizer.exe' }

if (-not (Test-Path $source)) {
    throw "Cannot find $source"
}

if (-not (Get-Module -ListAvailable -Name ps2exe)) {
    Write-Host 'The ps2exe module is not installed.' -ForegroundColor Yellow
    Write-Host 'Install it for the current user with:' -ForegroundColor Yellow
    Write-Host '    Install-Module ps2exe -Scope CurrentUser' -ForegroundColor Cyan
    Write-Host ''
    Write-Host 'Or skip the build and use RAM-Optimizer.cmd, which needs no module.' -ForegroundColor Gray
    exit 1
}

Import-Module ps2exe

Write-Host "Building $OutputPath ..." -ForegroundColor Cyan

Invoke-ps2exe `
    -inputFile   $source `
    -outputFile  $OutputPath `
    -noConsole `
    -STA `
    -title       'RAM Optimizer' `
    -description 'Pick which apps to close to free RAM' `
    -product     'win-ram-disk-toolkit' `
    -version     '1.1.0'

if (Test-Path $OutputPath) {
    $size = (Get-Item $OutputPath).Length / 1KB
    Write-Host ('Done: {0} ({1:N0} KB)' -f $OutputPath, $size) -ForegroundColor Green
} else {
    throw 'ps2exe reported success but no output file was produced.'
}
