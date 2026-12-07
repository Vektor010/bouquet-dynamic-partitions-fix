# Collectors module: pulls raw device artifacts, starts/stops 1 Hz temp logger,
# and records + verifies Perfetto traces (downloaded to PC before device cleanup).

function Start-DeviceTempLogger {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [string]$RemoteCsv = "/data/local/tmp/tulip_bench/temp_trace.csv",
        [int]$IntervalSec = 1
    )
    $res = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "/data/local/tmp/tulip_bench/device_temp_logger.sh start '$RemoteCsv' $IntervalSec"
    if ($res.ExitCode -ne 0) {
        throw "Failed to start device_temp_logger: rc=$($res.ExitCode) $($res.StdOut)"
    }
    return $res.StdOut
}

function Stop-AndPullTempLogger {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$LocalCsv,
        [string]$RemoteCsv = "/data/local/tmp/tulip_bench/temp_trace.csv"
    )
    $stopRes = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "/data/local/tmp/tulip_bench/device_temp_logger.sh stop"
    $pullRes = Invoke-AdbCmd -AdbPath $AdbPath -Serial $Serial -Args @("pull", $RemoteCsv, $LocalCsv)
    $valid = ($pullRes.ExitCode -eq 0) -and (Test-Path $LocalCsv) -and ((Get-Item $LocalCsv).Length -gt 0)
    if ($valid) {
        [void](Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "rm -f '$RemoteCsv'")
    }
    return [pscustomobject]@{
        StopOutput = $stopRes.StdOut
        PullOk     = $valid
        LocalPath  = $LocalCsv
        Bytes      = if (Test-Path $LocalCsv) { (Get-Item $LocalCsv).Length } else { 0 }
    }
}

function Read-CurrentDeviceTelemetry {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$RefThermalPath
    )
    $cmd = " . /data/local/tmp/tulip_bench/lib_common.sh; t=\$(read_temp_c '$RefThermalPath'); b=\$(read_battery_state); n=\$(read_navigation_mode); echo ""TEMP=\${t}|\${b}|\${n}"" "
    $res = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command $cmd
    $temp = "NA"; $bat = "NA"; $chg = "NA"; $nav = "NA"
    if ($res.StdOut -match 'TEMP=([^|]+)') { $temp = $Matches[1] }
    if ($res.StdOut -match 'BAT_LEVEL=([^|]+)') { $bat = $Matches[1] }
    if ($res.StdOut -match 'BAT_CHARGING=([^|]+)') { $chg = $Matches[1] }
    if ($res.StdOut -match 'NAV_MODE=([^|]+)') { $nav = $Matches[1] }
    return [pscustomobject]@{
        TempC        = $temp
        BatteryLevel = $bat
        Charging     = $chg
        NavMode      = $nav
        Ok           = ($res.ExitCode -eq 0)
    }
}

function Invoke-PullIterationArtifacts {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$RemotePrefix,
        [Parameter(Mandatory = $true)][string]$LocalPrefix
    )
    $suffixes = @("_am_start.txt", "_gfxinfo.txt", "_meminfo.txt", "_thermalservice.txt", "_logcat_filtered.txt", "_settings_under_ram.txt", "_sys_meminfo.txt", "_thermal_sustained.csv", "_thermalservice_post.txt")
    $pulled = @()
    $pullErrors = @()
    foreach ($suf in $suffixes) {
        $rPath = "${RemotePrefix}${suf}"
        $exists = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "[ -f '$rPath' ] && echo YES || echo NO"
        if ($exists.StdOut -match 'YES') {
            $lPath = "${LocalPrefix}${suf}"
            $p = Invoke-AdbCmd -AdbPath $AdbPath -Serial $Serial -Args @("pull", $rPath, $lPath)
            if ($p.ExitCode -eq 0 -and (Test-Path $lPath)) {
                $pulled += $lPath
                [void](Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "rm -f '$rPath'")
            } else {
                $pullErrors += "Failed pulling $rPath (rc=$($p.ExitCode))"
            }
        }
    }
    return [pscustomobject]@{
        PulledFiles = $pulled
        Errors      = $pullErrors
    }
}

function Invoke-PerfettoTraceCapture {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$LocalTracePath,
        [Parameter(Mandatory = $true)][string]$LocalLogPath,
        [int]$DurationMs = 8000,
        [string]$WorkloadShellCmd = "am start -W -S com.android.settings/.Settings >/dev/null 2>&1; cmd statusbar expand-notifications; sleep 0.5; cmd statusbar expand-settings; sleep 0.5; cmd statusbar collapse; sleep 0.4; input keyevent 187; sleep 0.5; input keyevent 3"
    )

    $pbtx = @"
buffers: {
  size_kb: 32768
  fill_policy: RING_BUFFER
}
buffers: {
  size_kb: 4096
  fill_policy: DISCARD
}
data_sources: {
  config {
    name: "android.surfaceflinger.frametimeline"
  }
}
data_sources: {
  config {
    name: "android.packages_list"
    target_buffer: 1
  }
}
data_sources: {
  config {
    name: "linux.process_stats"
    target_buffer: 1
    process_stats_config {
      scan_all_processes_on_start: true
      proc_stats_poll_ms: 1000
    }
  }
}
data_sources: {
  config {
    name: "linux.sys_stats"
    target_buffer: 1
    sys_stats_config {
      meminfo_period_ms: 1000
      vmstat_period_ms: 1000
      psi_period_ms: 500
    }
  }
}
data_sources: {
  config {
    name: "linux.ftrace"
    ftrace_config {
      ftrace_events: "sched/sched_switch"
      ftrace_events: "sched/sched_waking"
      ftrace_events: "sched/sched_process_free"
      ftrace_events: "power/cpu_frequency"
      ftrace_events: "power/suspend_resume"
      ftrace_events: "lowmemorykiller/lowmemorykiller_kill"
      ftrace_events: "oom/oom_score_adj_update"
      ftrace_events: "binder/binder_transaction"
      ftrace_events: "binder/binder_transaction_received"
      ftrace_events: "binder/binder_lock"
      ftrace_events: "binder/binder_locked"
      ftrace_events: "binder/binder_unlock"
      ftrace_events: "vmscan/mm_vmscan_direct_reclaim_begin"
      ftrace_events: "vmscan/mm_vmscan_kswapd_wake"
      atrace_categories: "gfx"
      atrace_categories: "view"
      atrace_categories: "wm"
      atrace_categories: "am"
      atrace_categories: "memory"
      atrace_categories: "binder_driver"
      atrace_categories: "binder_lock"
      atrace_categories: "sched"
      atrace_categories: "hal"
      atrace_apps: "*"
    }
  }
}
duration_ms: $DurationMs
"@

    $tmpCfg = Join-Path $env:TEMP ("tulip_perf_" + [guid]::NewGuid().ToString("N") + ".pbtx")
    [System.IO.File]::WriteAllText($tmpCfg, ($pbtx -replace "`r`n", "`n"), (New-Object System.Text.UTF8Encoding $false))

    $remoteCfg = "/data/local/tmp/tulip_bench/perfetto_cfg.pbtx"
    $remoteTrace = "/data/misc/perfetto-traces/tulip_bench_trace.perfetto-trace"
    $remotePerfLog = "/data/local/tmp/tulip_bench/perfetto_run.log"

    try {
        $pCfg = Invoke-AdbCmd -AdbPath $AdbPath -Serial $Serial -Args @("push", $tmpCfg, $remoteCfg)
        if ($pCfg.ExitCode -ne 0) {
            return [pscustomobject]@{ Status = "FAIL"; Reason = "Push perfetto config failed: $($pCfg.StdOut)"; Bytes = 0; LocalPath = $LocalTracePath }
        }

        $shCmd = @"
rm -f '$remoteTrace' '$remotePerfLog'
perfetto --txt -c '$remoteCfg' -o '$remoteTrace' > '$remotePerfLog' 2>&1 &
_ppid=`$!
sleep 1.0
($WorkloadShellCmd) >/dev/null 2>&1
wait `$_ppid
_prc=`$?
cat '$remotePerfLog' 2>&1
exit `$_prc
"@
        $runRes = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command ($shCmd -replace "`r`n", "`n") -TimeoutMs ($DurationMs + 30000)
        [System.IO.File]::WriteAllText($LocalLogPath, $runRes.StdOut, (New-Object System.Text.UTF8Encoding $false))

        # Mandatory: pull trace to PC and verify non-empty BEFORE removing from device
        $pullRes = Invoke-AdbCmd -AdbPath $AdbPath -Serial $Serial -Args @("pull", $remoteTrace, $LocalTracePath) -TimeoutMs 120000
        $localBytes = if (Test-Path $LocalTracePath) { (Get-Item $LocalTracePath).Length } else { 0 }

        if ($runRes.ExitCode -ne 0 -or $pullRes.ExitCode -ne 0 -or $localBytes -lt 1024) {
            return [pscustomobject]@{
                Status    = "FAIL"
                Reason    = "Perfetto capture/pull failed: runRc=$($runRes.ExitCode) pullRc=$($pullRes.ExitCode) bytes=$localBytes"
                Bytes     = $localBytes
                LocalPath = $LocalTracePath
            }
        }

        [void](Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "rm -f '$remoteTrace' '$remoteCfg' '$remotePerfLog'")
        return [pscustomobject]@{
            Status    = "PASS"
            Reason    = ""
            Bytes     = $localBytes
            LocalPath = $LocalTracePath
        }
    } finally {
        Remove-Item -Force $tmpCfg -ErrorAction SilentlyContinue
    }
}

Export-ModuleMember -Function Start-DeviceTempLogger, Stop-AndPullTempLogger, Read-CurrentDeviceTelemetry, Invoke-PullIterationArtifacts, Invoke-PerfettoTraceCapture
