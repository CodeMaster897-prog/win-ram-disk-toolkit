<#
.SYNOPSIS
    Picker UI for choosing which apps to close / limit.

.DESCRIPTION
    Lists the toolkit's target apps, shows which are running and how much RAM each
    is holding, and lets you tick the ones to act on. Protected processes (editors,
    terminals, build tools) are never listed as targets.

    Selections are remembered in %APPDATA%\win-ram-disk-toolkit\selection.json.

.NOTES
    Requires STA. powershell.exe is STA by default; pwsh.exe is not, so launch
    this with:  pwsh -STA -File .\scripts\Optimize-RAM-GUI.ps1
#>

#Requires -Version 5.1

[CmdletBinding()]
param(
    # Render the window to a PNG and exit without showing it. Used to regenerate
    # docs\picker.png; also handy for attaching the UI state to a bug report.
    [string] $CaptureTo
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# ---------------------------------------------------------------- catalog ----

# Process names (no .exe) grouped by what they are. Add rows here to extend.
$Catalog = [ordered]@{
    'Browsers'       = @('chrome', 'msedge', 'firefox', 'brave', 'opera', 'vivaldi')
    'Communication'  = @('Discord', 'Telegram', 'WhatsApp', 'Signal', 'Teams', 'slack', 'zoom')
    'Game launchers' = @('Steam', 'steamwebhelper', 'EpicGamesLauncher', 'Battle.net',
                         'GOG Galaxy', 'Ubisoft Connect', 'EA Desktop', 'RiotClientServices')
    'Media & capture'= @('Spotify', 'obs64', 'obs32', 'Medal', 'wallpaper64', 'wallpaper32',
                         'NVIDIA Share')
    'Background'     = @('OneDrive', 'GameBar', 'WidgetService', 'NewsAndInterests',
                         'PhoneExperienceHost', 'Razer Synapse', 'LogiOptions')
    'Dev runtimes'   = @('node', 'python', 'docker', 'postman', 'GitHubDesktop')
}

# Never offered as targets, never killed. Keep editors/terminals/builds alive.
$Protected = @(
    'code', 'code-insiders', 'vscode', 'devenv', 'msbuild',
    'pwsh', 'powershell', 'powershell_ise', 'cmd', 'wt', 'WindowsTerminal',
    'terminal', 'conhost', 'OpenConsole', 'explorer'
)

$ConfigDir  = Join-Path $env:APPDATA 'win-ram-disk-toolkit'
$ConfigFile = Join-Path $ConfigDir 'selection.json'

# ---------------------------------------------------------------- helpers ----

# Get-ProcessSnapshot and Get-PrivateWorkingSetByPid live in MemoryMetrics.ps1.
# They report PRIVATE working set: summing Get-Process's WorkingSet64 across a
# process group double-counts every shared DLL once per process and overstates
# usage by 2-5x. See MemoryMetrics.ps1 for the measurements.
. (Join-Path $PSScriptRoot 'MemoryMetrics.ps1')

function Import-Selection {
    # In capture mode, ignore saved state: a documentation screenshot must show
    # first-run behaviour, not whatever the last person running this had ticked.
    if ($CaptureTo) { return @() }
    if (Test-Path $ConfigFile) {
        try {
            $raw = Get-Content $ConfigFile -Raw -ErrorAction Stop | ConvertFrom-Json
            # PS 5.1 ConvertFrom-Json gives PSCustomObject, not a list, for a bare array of 1
            return @($raw)
        } catch {
            return @()
        }
    }
    return @()
}

function Export-Selection {
    param([string[]] $Names)
    try {
        if (-not (Test-Path $ConfigDir)) {
            New-Item -ItemType Directory -Path $ConfigDir -Force | Out-Null
        }
        $Names | ConvertTo-Json | Set-Content -Path $ConfigFile -Encoding UTF8
    } catch {
        # A config we cannot write is not worth failing the run over.
    }
}

function Stop-Selected {
    <# Kills every process matching $Names except protected ones. Returns a report. #>
    param([string[]] $Names)

    $killed  = [System.Collections.Generic.List[object]]::new()
    $skipped = [System.Collections.Generic.List[string]]::new()
    $failed  = [System.Collections.Generic.List[string]]::new()
    $freedMB = 0.0
    $byPid   = Get-PrivateWorkingSetByPid -Quiet

    foreach ($name in $Names) {
        if ($Protected -contains $name) {
            $skipped.Add($name) | Out-Null
            continue
        }
        foreach ($p in @(Get-Process -Name $name -ErrorAction SilentlyContinue)) {
            # Private working set: the RAM that actually comes back when this
            # process exits. Shared pages stay resident for whoever else maps them.
            $mb = [math]::Round($(if ($byPid.ContainsKey($p.Id)) { $byPid[$p.Id] } else { 0 }), 1)
            try {
                Stop-Process -Id $p.Id -Force -ErrorAction Stop
                $freedMB += $mb
                $killed.Add([pscustomobject]@{ Name = $p.ProcessName; Id = $p.Id; MB = $mb }) | Out-Null
            } catch {
                $failed.Add(('{0} (PID {1})' -f $p.ProcessName, $p.Id)) | Out-Null
            }
        }
    }

    return [pscustomobject]@{
        Killed  = $killed
        Skipped = $skipped
        Failed  = $failed
        FreedMB = [math]::Round($freedMB, 1)
    }
}

# ------------------------------------------------------------------- form ----

$form = New-Object System.Windows.Forms.Form
$form.Text            = 'RAM Optimizer - choose apps to close'
$form.Size            = New-Object System.Drawing.Size(620, 660)
$form.StartPosition   = 'CenterScreen'
$form.MinimumSize     = New-Object System.Drawing.Size(520, 480)
$form.Font            = New-Object System.Drawing.Font('Segoe UI', 9)

$header = New-Object System.Windows.Forms.Label
$header.Text      = 'Tick the apps to close. Running apps are ticked by default.'
$header.AutoSize  = $false
$header.Dock      = 'Top'
$header.Height    = 30
$header.Padding   = New-Object System.Windows.Forms.Padding(10, 8, 10, 0)
$form.Controls.Add($header)

$grid = New-Object System.Windows.Forms.DataGridView
$grid.Dock                      = 'Fill'
$grid.AllowUserToAddRows        = $false
$grid.AllowUserToDeleteRows     = $false
$grid.AllowUserToResizeRows     = $false
$grid.RowHeadersVisible         = $false
$grid.SelectionMode             = 'FullRowSelect'
$grid.MultiSelect               = $false
$grid.BackgroundColor           = [System.Drawing.Color]::White
$grid.BorderStyle               = 'None'
$grid.AutoSizeColumnsMode       = 'Fill'
$grid.ColumnHeadersHeightSizeMode = 'AutoSize'
$grid.EditMode                  = 'EditOnEnter'

$colCheck = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
$colCheck.HeaderText   = ''
$colCheck.Name         = 'Sel'
$colCheck.FillWeight   = 8
$grid.Columns.Add($colCheck) | Out-Null

foreach ($spec in @(
        @{ Name = 'App';      Header = 'App';      Weight = 34 },
        @{ Name = 'Category'; Header = 'Category'; Weight = 26 },
        @{ Name = 'Status';   Header = 'Status';   Weight = 16 },
        @{ Name = 'Ram';      Header = 'Private RAM'; Weight = 16 })) {
    $c = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $c.Name       = $spec.Name
    $c.HeaderText = $spec.Header
    $c.FillWeight = $spec.Weight
    $c.ReadOnly   = $true
    $grid.Columns.Add($c) | Out-Null
}
$grid.Columns['Ram'].DefaultCellStyle.Alignment = 'MiddleRight'

$form.Controls.Add($grid)
$grid.BringToFront()

# --- footer ---------------------------------------------------------------

$footer = New-Object System.Windows.Forms.Panel
$footer.Dock   = 'Bottom'
$footer.Height = 108
$form.Controls.Add($footer)

$summary = New-Object System.Windows.Forms.Label
$summary.AutoSize  = $false
$summary.Dock      = 'Top'
$summary.Height    = 22
$summary.Padding   = New-Object System.Windows.Forms.Padding(10, 2, 10, 0)
$summary.ForeColor = [System.Drawing.Color]::FromArgb(0, 90, 158)

$note = New-Object System.Windows.Forms.Label
$note.AutoSize  = $false
$note.Dock      = 'Top'
$note.Height    = 34
$note.Padding   = New-Object System.Windows.Forms.Padding(10, 2, 10, 0)
$note.ForeColor = [System.Drawing.Color]::DimGray
$note.Text      = "Always protected: editors (VS Code, Visual Studio), terminals (PowerShell, CMD, " +
                  "Windows Terminal), build tools, Explorer.`r`nClosing is a force-kill: unsaved work in a ticked app is lost."

# Docked siblings lay out highest-index-first, so adding the note before the
# summary puts the summary on top of it.
$footer.Controls.Add($note)
$footer.Controls.Add($summary)

$buttons = New-Object System.Windows.Forms.FlowLayoutPanel
$buttons.Dock          = 'Bottom'
$buttons.Height        = 46
$buttons.FlowDirection = 'RightToLeft'
$buttons.Padding       = New-Object System.Windows.Forms.Padding(8, 7, 8, 0)
$footer.Controls.Add($buttons)

function New-Button([string] $Text, [int] $Width) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text   = $Text
    $b.Width  = $Width
    $b.Height = 30
    $b.Margin = New-Object System.Windows.Forms.Padding(5, 0, 0, 0)
    return $b
}

$btnClose   = New-Button 'Close selected' 120
$btnCancel  = New-Button 'Cancel'          80
$btnRefresh = New-Button 'Refresh'         80
$btnNone    = New-Button 'Select none'     90
$btnRunning = New-Button 'Select running' 110

$btnClose.BackColor = [System.Drawing.Color]::FromArgb(196, 43, 28)
$btnClose.ForeColor = [System.Drawing.Color]::White
$btnClose.FlatStyle = 'Flat'
$btnClose.FlatAppearance.BorderSize = 0

foreach ($b in @($btnClose, $btnCancel, $btnRefresh, $btnNone, $btnRunning)) {
    $buttons.Controls.Add($b)
}

# ------------------------------------------------------------------ logic ----

function Update-Summary {
    $n = 0
    $mb = 0.0
    foreach ($row in $grid.Rows) {
        if ($row.Cells['Sel'].Value -eq $true -and $row.Tag.Running) {
            $n++
            $mb += $row.Tag.TotalMB
        }
    }
    if ($n -eq 0) {
        $summary.Text = 'Nothing selected that is currently running.'
    } else {
        $summary.Text = ('{0} running app(s) selected - about {1:N0} MB ({2:N2} GB) of private RAM would be freed.' -f
                         $n, $mb, ($mb / 1024))
    }
}

function Build-Rows {
    $remembered = Import-Selection
    $snap       = Get-ProcessSnapshot
    $firstRun   = ($remembered.Count -eq 0)

    $grid.Rows.Clear()

    foreach ($category in $Catalog.Keys) {
        foreach ($app in $Catalog[$category]) {
            if ($Protected -contains $app) { continue }

            $key     = $app.ToLowerInvariant()
            $running = $snap.ContainsKey($key)
            $count   = if ($running) { $snap[$key].Count }   else { 0 }
            $totalMB = if ($running) { $snap[$key].TotalMB } else { 0.0 }

            $status = if ($running) {
                if ($count -gt 1) { "running x$count" } else { 'running' }
            } else { '-' }

            $ram = if ($running) { '{0:N0} MB' -f $totalMB } else { '' }

            # On a first run, preselect whatever is running. After that, honour the
            # remembered list so the picker reopens the way it was left.
            $checked = if ($firstRun) { $running } else { $remembered -contains $app }

            $i = $grid.Rows.Add(@($checked, $app, $category, $status, $ram))
            $row = $grid.Rows[$i]
            $row.Tag = [pscustomobject]@{
                App = $app; Running = $running; TotalMB = $totalMB
            }
            if (-not $running) {
                $row.DefaultCellStyle.ForeColor = [System.Drawing.Color]::Gray
            }
        }
    }
    Update-Summary
}

function Get-Checked {
    $out = [System.Collections.Generic.List[string]]::new()
    foreach ($row in $grid.Rows) {
        if ($row.Cells['Sel'].Value -eq $true) { $out.Add($row.Tag.App) | Out-Null }
    }
    return $out.ToArray()
}

# Commit the checkbox immediately so the summary tracks clicks rather than lagging
# a cell behind.
$grid.Add_CurrentCellDirtyStateChanged({
    if ($grid.IsCurrentCellDirty) {
        $grid.CommitEdit([System.Windows.Forms.DataGridViewDataErrorContexts]::Commit)
    }
})
$grid.Add_CellValueChanged({ Update-Summary })

$btnRunning.Add_Click({
    foreach ($row in $grid.Rows) { $row.Cells['Sel'].Value = [bool] $row.Tag.Running }
    Update-Summary
})
$btnNone.Add_Click({
    foreach ($row in $grid.Rows) { $row.Cells['Sel'].Value = $false }
    Update-Summary
})
$btnRefresh.Add_Click({ Build-Rows })
$btnCancel.Add_Click({ $form.Close() })

$btnClose.Add_Click({
    $selected = Get-Checked

    $live = @($selected | Where-Object {
        $n = $_; @(Get-Process -Name $n -ErrorAction SilentlyContinue).Count -gt 0
    })

    if ($live.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'None of the ticked apps are running.', 'Nothing to close',
            'OK', 'Information') | Out-Null
        return
    }

    # Only persist once there is something real to act on. Saving before this
    # check meant a stray Enter keypress wrote a selection the user never made.
    Export-Selection $selected

    $confirm = [System.Windows.Forms.MessageBox]::Show(
        ("Force-close these {0} app(s)?`r`n`r`n{1}`r`n`r`nUnsaved work in them will be lost." -f
            $live.Count, ($live -join ', ')),
        'Confirm', 'YesNo', 'Warning')
    if ($confirm -ne 'Yes') { return }

    $form.Cursor = 'WaitCursor'
    $report = Stop-Selected $live
    $form.Cursor = 'Default'

    $lines = @(('Closed {0} process(es), about {1:N0} MB of private RAM freed.' -f $report.Killed.Count, $report.FreedMB))
    if ($report.Failed.Count)  { $lines += ''; $lines += ('Could not close: ' + ($report.Failed -join ', ')) }
    if ($report.Skipped.Count) { $lines += ''; $lines += ('Protected, left running: ' + ($report.Skipped -join ', ')) }

    [System.Windows.Forms.MessageBox]::Show(($lines -join "`r`n"), 'Done', 'OK', 'Information') | Out-Null
    Build-Rows
})

$form.AcceptButton = $btnClose
$form.CancelButton = $btnCancel

Build-Rows

if ($CaptureTo) {
    # DrawToBitmap renders the control tree directly, so the result does not
    # depend on where the window sits or how the display is scaled.
    $form.Show()
    [System.Windows.Forms.Application]::DoEvents()
    $form.Refresh()

    $bmp = New-Object System.Drawing.Bitmap($form.Width, $form.Height)
    $form.DrawToBitmap($bmp, (New-Object System.Drawing.Rectangle(0, 0, $form.Width, $form.Height)))

    $dir = Split-Path -Parent $CaptureTo
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $bmp.Save($CaptureTo, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()

    Write-Host ("Saved {0} ({1}x{2})" -f $CaptureTo, $form.Width, $form.Height)
    $form.Close()
    $form.Dispose()
    return
}

[void] $form.ShowDialog()
$form.Dispose()
