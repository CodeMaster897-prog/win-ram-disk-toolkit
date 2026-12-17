<#
.SYNOPSIS
    Correct per-process memory measurement. Dot-source this; it defines functions only.

.DESCRIPTION
    WHY THIS FILE EXISTS

    The obvious way to measure a process group is to sum Get-Process's WorkingSet64.
    That is wrong, and wrong in the direction that flatters the tool.

    WorkingSet64 is TOTAL working set: it counts every page resident for that
    process, including SHARED pages. ntdll, kernelbase, combase, rpcrt4 and the
    CRT are mapped into essentially every process on the machine, and each one
    reports those same physical pages as its own. Summing across a group
    therefore counts one physical page once per member.

    Measured on the 8 GB machine this toolkit was written for:

        group      n    sum(WorkingSet64)   sum(WorkingSetPrivate)   inflation
        svchost    95         760 MB                157 MB             4.8x
        powershell  9         229 MB                 77 MB             3.0x
        chrome     17         691 MB                375 MB             1.8x
        ALL       288       4,546 MB              2,110 MB             2.2x

    The error scales with process count, so it is worst exactly where a tool is
    most likely to claim a big win.

    WorkingSetPrivate (exposed by Win32_PerfRawData_PerfProc_Process, and what
    Task Manager labels "private working set") counts only pages private to the
    process. That is the number that actually goes away when the process exits.

    THREE DIFFERENT NUMBERS, DO NOT MIX THEM

      WorkingSet64        resident, incl. shared  - safe per-process, never sum
      WorkingSetPrivate   resident, private only  - safe to sum. Use this.
      PrivateMemorySize64 commit charge           - pagefile-backed, NOT resident

    Commit is not RAM. A process can hold 590 MB of commit while only 32 MB is
    resident; the rest lives in the pagefile or the compression store.
#>

function Get-PrivateWorkingSetByPid {
    <#
    .SYNOPSIS
        Returns a hashtable: PID -> private working set in MB.
    .DESCRIPTION
        Falls back to WorkingSet64 if the perf class is unavailable, and reports
        that it did so, because a silent fallback to the wrong metric is how this
        bug shipped in the first place.
    #>
    [CmdletBinding()]
    param([switch] $Quiet)

    $map = @{}
    try {
        $perf = Get-CimInstance Win32_PerfRawData_PerfProc_Process -ErrorAction Stop |
                Where-Object { $_.IDProcess -and $_.Name -ne '_Total' }
        foreach ($p in $perf) { $map[[int]$p.IDProcess] = $p.WorkingSetPrivate / 1MB }
        return $map
    } catch {
        if (-not $Quiet) {
            Write-Warning 'Private working set unavailable; falling back to total working set.'
            Write-Warning 'Figures will OVERSTATE usage for multi-process apps.'
        }
        foreach ($p in Get-Process -ErrorAction SilentlyContinue) {
            $map[$p.Id] = $p.WorkingSet64 / 1MB
        }
        return $map
    }
}

function Get-ProcessSnapshot {
    <#
    .SYNOPSIS
        Returns a hashtable: lowercase process name -> @{ Count; TotalMB; CommitMB }
    .DESCRIPTION
        TotalMB is summed private working set - safe to add across processes.
        CommitMB is summed commit charge, kept separate because it is a different
        quantity and conflating them is the bug this file exists to prevent.
    #>
    [CmdletBinding()]
    param([switch] $Quiet)

    $byPid = Get-PrivateWorkingSetByPid -Quiet:$Quiet
    $snap  = @{}

    foreach ($p in Get-Process -ErrorAction SilentlyContinue) {
        $key = $p.ProcessName.ToLowerInvariant()
        if (-not $snap.ContainsKey($key)) {
            $snap[$key] = @{ Count = 0; TotalMB = 0.0; CommitMB = 0.0 }
        }
        $snap[$key].Count++
        $snap[$key].CommitMB += $p.PrivateMemorySize64 / 1MB
        if ($byPid.ContainsKey($p.Id)) {
            $snap[$key].TotalMB += $byPid[$p.Id]
        }
    }
    return $snap
}

function Get-MemoryPressure {
    <#
    .SYNOPSIS
        The numbers that actually indicate whether this machine is in trouble.
    .DESCRIPTION
        HardFaultsPerSec is the one that matters. It is Memory\Page Reads/sec -
        reads from disk to resolve a fault. Memory\Page Faults/sec is a different
        counter that includes SOFT faults, routinely sits in the tens of
        thousands on a perfectly healthy machine, and means nothing on its own.

        Sustained hard faults above a few hundred per second while idle means the
        machine is thrashing: it is reading from disk to feed itself rather than
        to do your work.
    #>
    [CmdletBinding()]
    param([int] $SampleSeconds = 5)

    $os = Get-CimInstance Win32_OperatingSystem
    $a  = Get-CimInstance Win32_PerfRawData_PerfOS_Memory
    $t0 = Get-Date
    Start-Sleep -Seconds $SampleSeconds
    $b  = Get-CimInstance Win32_PerfRawData_PerfOS_Memory
    $dt = ((Get-Date) - $t0).TotalSeconds

    $standby = ($b.StandbyCacheNormalPriorityBytes +
                $b.StandbyCacheReserveBytes +
                $b.StandbyCacheCoreBytes)

    [pscustomobject]@{
        PhysicalGB       = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
        AvailableGB      = [math]::Round($b.AvailableBytes / 1GB, 2)
        StandbyGB        = [math]::Round($standby / 1GB, 2)
        FreeGB           = [math]::Round($b.FreeAndZeroPageListBytes / 1GB, 2)
        CommittedGB      = [math]::Round($b.CommittedBytes / 1GB, 2)
        CommitLimitGB    = [math]::Round($b.CommitLimit / 1GB, 2)
        OvercommitRatio  = [math]::Round($b.CommittedBytes / ($os.TotalVisibleMemorySize * 1KB), 2)
        HardFaultsPerSec = [math]::Round(($b.PageReadsPersec - $a.PageReadsPersec) / $dt, 1)
        PagesInPerSec    = [math]::Round(($b.PagesInputPersec - $a.PagesInputPersec) / $dt, 1)
        PagingMBPerSec   = [math]::Round((($b.PagesInputPersec - $a.PagesInputPersec) / $dt) * 4096 / 1MB, 2)
    }
}
