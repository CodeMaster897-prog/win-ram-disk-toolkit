# win-ram-disk-toolkit

Scripts for diagnosing and reducing RAM and disk pressure on a low-memory Windows 11 machine
(originally written for an 8 GB RAM / 237 GB SSD laptop that sat at ~0.7 GB free RAM and ~30 GB free disk).

Everything here is plain PowerShell, `.bat`, `.reg` and AutoHotkey — no dependencies, no installers.

## What's in here

### `scripts/`

| Script | Admin? | What it does |
|---|---|---|
| `List-StartupApps.ps1` | no | Dumps every startup entry: HKCU/HKLM `Run` + `RunOnce`, both Startup folders, logon scheduled tasks, auto-start non-Microsoft services. |
| `Kill-NonSystemApps.ps1` | no | Force-kills a list of memory-hungry user apps (browsers, Discord, Spotify, game launchers, OBS, …) and reports MB freed. Honours an exception list. |
| `Set-Pagefile.ps1` | **yes** | Switches `C:\pagefile.sys` off Windows auto-management to a fixed 4096–8192 MB. Reboot required. |
| `Limit-SteamEpic.ps1` | **yes** | Caps Steam / Epic launchers (and `steamwebhelper`, `steamservice`, `GameOverlayUI`) via IFEO `ProcessMemoryLimit`. |
| `Remove-SteamEpicLimits.ps1` | **yes** | Removes the IFEO keys the above creates. |
| `Limit-Chrome.ps1` | no | Reports current Chrome process count and total RAM, then prints the recommended flags. |
| `Create-Chrome-Shortcut.ps1` | no | Desktop shortcut launching Chrome with a **2 GB** heap cap + Memory Saver. |
| `Create-Chrome-Shortcut-5GB.ps1` | no | Same with a **5 GB** cap. On an 8 GB machine this is close to no cap at all — prefer the 2 GB one. |
| `Create-Hotkey-Shortcut.ps1` | no | Desktop shortcut for `Kill-NonSystemApps.ps1` bound to `Ctrl+Alt+L`. |

### `registry/`

`Disable-Discord-HWAccel.reg` — turns off Discord hardware acceleration, starts it minimised, skips host update, and clears its `Run` entries.

### `hotkeys/`

`Kill-NonSystemApps-Hotkey.ahk` — AutoHotkey v1 script binding **`Shift+L`** to the kill script (`Ctrl+Shift+L` for a visible report).

Windows shortcut hotkeys only support `Ctrl+Alt+<key>`, so a bare `Shift+L` needs AutoHotkey.

### `Optimize-RAM.bat`

Menu wrapper that runs any of the above. Options 1 and 5 need an elevated prompt.

## Exception list

`Kill-NonSystemApps.ps1` never kills:

```
code, Code, code-insiders, vscode, devenv, msbuild,
pwsh, powershell, cmd, wt, WindowsTerminal, terminal, conhost
```

So your editor, terminal and any build in flight survive the hotkey. Add to `$Exceptions` at the
top of the script to protect more.

## Usage

```powershell
# See what starts with Windows
powershell -ExecutionPolicy Bypass -File .\scripts\List-StartupApps.ps1

# Free RAM now
powershell -ExecutionPolicy Bypass -File .\scripts\Kill-NonSystemApps.ps1

# Pagefile + launcher caps (elevated prompt)
powershell -ExecutionPolicy Bypass -File .\scripts\Set-Pagefile.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\Limit-SteamEpic.ps1
```

Disabling a startup entry is a one-liner:

```powershell
Remove-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "Steam"
```

## Caveats

- **Pagefile below RAM size breaks hibernation and kernel crash dumps.** With 8 GB RAM, 8 GB max
  is the floor if you want either. Going lower trades disk for OOM crashes under memory pressure.
- **IFEO `ProcessMemoryLimit` is a hard cap.** A launcher that genuinely needs more will fail rather
  than page. Run `Remove-SteamEpicLimits.ps1` if a launcher starts misbehaving.
- **Chrome re-adds its own `Run` entry** after updates or a relaunch. Re-check `List-StartupApps.ps1`
  periodically; removing it is not permanent.
- `Kill-NonSystemApps.ps1` force-kills. Unsaved work in a targeted app is lost. The exception list
  exists for exactly this reason — extend it before binding the hotkey.
- Windows auto-managed pagefiles regrow. If `pagefile.sys` creeps back up, the fixed-size setting
  did not stick (usually because the script was not elevated).

## License

MIT
