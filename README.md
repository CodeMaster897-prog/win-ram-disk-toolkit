# win-ram-disk-toolkit

PowerShell scripts for diagnosing and reducing RAM and disk pressure on low-memory Windows 11 machines.

Written while digging into an 8 GB RAM / 237 GB SSD laptop that sat at ~0.7 GB free RAM and ~30 GB
free disk. No dependencies, no installer, nothing phones home — plain PowerShell, `.bat`, `.reg` and
AutoHotkey.

## Quick start

Double-click **`RAM-Optimizer.cmd`** to open the picker, or **`Optimize-RAM.bat`** for the full menu.

<img src="docs/picker.png" alt="The picker UI listing apps by category with live RAM figures" width="620">

The picker lists every app the toolkit knows about, shows which are running and how much RAM each is
holding, and lets you tick the ones to close. Whatever you tick is remembered in
`%APPDATA%\win-ram-disk-toolkit\selection.json`, so the next run reopens the way you left it.

Want a real `.exe`? `scripts\Build-Exe.ps1` wraps the picker with [ps2exe]:

```powershell
Install-Module ps2exe -Scope CurrentUser
.\scripts\Build-Exe.ps1
```

That produces `RAM-Optimizer.exe` in the repo root. It is a self-extracting PowerShell host rather
than a compiled binary, so it still needs PowerShell installed, and some antivirus products flag
ps2exe output. The `.cmd` launcher does the same job with no build step.

[ps2exe]: https://github.com/MScholtes/PS2EXE

## What's in here

### `scripts/`

| Script | Admin? | What it does |
|---|:-:|---|
| `Optimize-RAM-GUI.ps1` | no | The picker UI. Lists target apps with live RAM, remembers your selection, force-closes what you tick. |
| `List-StartupApps.ps1` | no | Dumps every startup entry: HKCU/HKLM `Run` + `RunOnce`, both Startup folders, logon scheduled tasks, auto-start non-Microsoft services. |
| `Kill-NonSystemApps.ps1` | no | Headless version of the picker — closes a fixed list with no prompt. Good for a hotkey. |
| `Create-Chrome-Shortcut.ps1` | no | Desktop shortcut launching Chrome with a `-HeapMB` per-renderer V8 cap (default 2048) plus Memory Saver. |
| `Create-Hotkey-Shortcut.ps1` | no | Desktop shortcuts for the picker (`Ctrl+Alt+R`) and the kill script (`Ctrl+Alt+L`). |
| `Limit-Chrome.ps1` | no | Reports Chrome's current process count and total RAM, then prints the recommended flags. |
| `Set-Pagefile.ps1` | **yes** | Takes `C:\pagefile.sys` off auto-management and pins it to 4096–8192 MB. Reboot required. |
| `Limit-SteamEpic.ps1` | **yes** | Caps Steam / Epic launchers (and `steamwebhelper`, `steamservice`, `GameOverlayUI`) via IFEO `ProcessMemoryLimit`. |
| `Remove-SteamEpicLimits.ps1` | **yes** | Removes the IFEO keys the above creates. |
| `Build-Exe.ps1` | no | Builds `RAM-Optimizer.exe` from the picker via ps2exe. |

### `registry/`

`Disable-Discord-HWAccel.reg` — turns off Discord hardware acceleration, starts it minimised, skips
host update, clears its `Run` entries.

### `hotkeys/`

`Kill-NonSystemApps-Hotkey.ahk` — AutoHotkey v1 script binding **`Shift+L`** to the kill script
(`Ctrl+Shift+L` for a visible report). Windows `.lnk` hotkeys only support `Ctrl+Alt+<key>`, so a
bare `Shift+L` needs AutoHotkey.

## What never gets closed

Both the picker and the kill script refuse to touch:

```
code, code-insiders, vscode, devenv, msbuild,
pwsh, powershell, powershell_ise, cmd, wt, WindowsTerminal,
terminal, conhost, OpenConsole, explorer
```

Your editor, terminal, and any build in flight survive. Extend `$Protected` at the top of either
script to protect more.

## Adding your own apps

Edit `$Catalog` in `scripts\Optimize-RAM-GUI.ps1`. Keys are category labels, values are process names
without `.exe`:

```powershell
$Catalog = [ordered]@{
    'Browsers' = @('chrome', 'msedge', 'firefox')
    'My stuff' = @('SomeApp', 'AnotherApp')
}
```

Find a process name with `Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 20 ProcessName, @{N='MB';E={[int]($_.WorkingSet64/1MB)}}`.

To regenerate the screenshot above after changing the catalog:

```powershell
powershell -STA -File .\scripts\Optimize-RAM-GUI.ps1 -CaptureTo .\docs\picker.png
```

## Caveats

These are the things that bite. Read them before running anything with **yes** in the Admin column.

- **A pagefile smaller than RAM breaks hibernation and kernel crash dumps.** With 8 GB RAM, 8 GB max
  is the floor if you want either. Lower trades disk for OOM crashes under memory pressure.
- **IFEO `ProcessMemoryLimit` is a hard ceiling, not a hint.** A launcher that genuinely needs more
  fails rather than pages. Run `Remove-SteamEpicLimits.ps1` if a launcher starts misbehaving.
- **Closing is a force-kill.** Unsaved work in a ticked app is lost. The picker confirms first; the
  headless `Kill-NonSystemApps.ps1` does not.
- **Chrome's heap cap is per renderer, not per browser.** Chrome spawns many renderers, so the flag
  relieves pressure rather than imposing a total quota. A 5 GB cap on an 8 GB machine does close to
  nothing.
- **Chrome re-adds its own `Run` entry** after updates. Removing it is not permanent — re-check with
  `List-StartupApps.ps1` now and then.
- **Windows auto-managed pagefiles regrow.** If `pagefile.sys` creeps back up after
  `Set-Pagefile.ps1`, the script was not elevated and the fixed size never applied.
- **Disabling startup entries only helps at boot.** Expect no change in current RAM until you reboot.

## License

MIT
