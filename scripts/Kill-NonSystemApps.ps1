<#
.SYNOPSIS
Kills non-system, user-space applications to free RAM
.DESCRIPTION
Targets known memory-hungry apps (Chrome, Discord, Steam, etc.) while preserving system processes.
Run as regular user (not admin) to kill your own processes.
#>

$ErrorActionPreference = "Continue"

# Apps to kill (process names without .exe)
$TargetApps = @(
    "chrome",
    "Discord",
    "Steam",
    "EpicGamesLauncher",
    "Spotify",
    "Teams",
    "slack",
    "zoom",
    "postman",
    "node",           # Node.js processes
    "npm",
    "npx",
    "python",
    "docker",
    "docker-compose",
    "GitHubDesktop",
    "obs64",
    "obs32",
    "wallpaper64",    # Wallpaper Engine
    "wallpaper32",
    "Medal",
    "NVIDIA Share",   # ShadowPlay
    "NVIDIA Container",
    "Razer Synapse",
    "LogiOptions",
    "OneDrive",
    "msedge",         # Edge
    "firefox",
    "brave",
    "opera",
    "vivaldi",
    "Telegram",
    "WhatsApp",
    "Signal",
    "Battle.net",
    "GOG Galaxy",
    "Ubisoft Connect",
    "EA Desktop",
    "Xbox Game Bar",
    "GameBar",
    "WidgetService",
    "NewsAndInterests"
)

# EXCEPTIONS - processes to NEVER kill (case-insensitive)
$Exceptions = @(
    "code",           # VS Code
    "Code",           # VS Code (alt)
    "pwsh",           # PowerShell 7+
    "powershell",     # Windows PowerShell
    "cmd",            # Command Prompt
    "wt",             # Windows Terminal
    "WindowsTerminal",# Windows Terminal (alt)
    "terminal",       # Generic terminal
    "conhost",        # Console host (don't kill - kills terminal sessions)
    "code-insiders",  # VS Code Insiders
    "vscode",         # VS Code (some builds)
    "devenv",         # Visual Studio
    "msbuild"         # MSBuild (VS build)
)

. (Join-Path $PSScriptRoot 'MemoryMetrics.ps1')

Write-Host "=== Killing non-system apps to free RAM ===" -ForegroundColor Cyan
Write-Host "Exceptions active: VS Code, PowerShell, Terminal, CMD, VS" -ForegroundColor Gray
$TotalFreed = 0
# Private working set, not WorkingSet64: summing total working set across a
# process group counts every shared DLL once per process. See MemoryMetrics.ps1.
$ByPid = Get-PrivateWorkingSetByPid

function ShouldKill($procName) {
    $lower = $procName.ToLower()
    foreach ($exc in $Exceptions) {
        if ($lower -eq $exc.ToLower()) { return $false }
    }
    return $true
}

foreach ($app in $TargetApps) {
    $procs = Get-Process -Name $app -ErrorAction SilentlyContinue
    if ($procs) {
        foreach ($proc in $procs) {
            if (-not (ShouldKill $proc.ProcessName)) {
                Write-Host "  Skipped (exception): $($proc.ProcessName) (PID $($proc.Id))" -ForegroundColor Gray
                continue
            }
            try {
                $memMB = [math]::Round($(if ($ByPid.ContainsKey($proc.Id)) { $ByPid[$proc.Id] } else { 0 }), 1)
                $TotalFreed += $memMB
                Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
                Write-Host "  Killed: $($proc.ProcessName) (PID $($proc.Id)) - ${memMB} MB" -ForegroundColor Yellow
            } catch {
                Write-Host "  Failed: $($proc.ProcessName) - $_" -ForegroundColor Red
            }
        }
    }
}

# Also kill child Chrome processes (they're separate processes)
$chromeProcs = Get-Process -Name "chrome" -ErrorAction SilentlyContinue
if ($chromeProcs) {
    foreach ($proc in $chromeProcs) {
        if (-not (ShouldKill $proc.ProcessName)) { continue }
        try {
            $memMB = [math]::Round($(if ($ByPid.ContainsKey($proc.Id)) { $ByPid[$proc.Id] } else { 0 }), 1)
            $TotalFreed += $memMB
            Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
            Write-Host "  Killed Chrome child: PID $($proc.Id) - ${memMB} MB" -ForegroundColor Yellow
        } catch {}
    }
}

Write-Host "`n=== Done ===" -ForegroundColor Green
Write-Host "Estimated private RAM freed: $([math]::Round($TotalFreed, 1)) MB ($([math]::Round($TotalFreed/1024, 2)) GB)" -ForegroundColor Cyan
Write-Host "`nNote: Apps will restart if they have background services/startup entries." -ForegroundColor Gray
Write-Host "Protected: VS Code, PowerShell, CMD, Windows Terminal, Visual Studio" -ForegroundColor Gray