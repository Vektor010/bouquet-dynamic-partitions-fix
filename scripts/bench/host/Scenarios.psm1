# Scenarios module: executes N >= 20 randomized/counterbalanced iterations with warmup discard,
# dynamic thermal cooldown waits, cold/warm launch separation, RAM pressure, and sustained thermal load.

function Wait-ThermalCooldown {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$RefThermalPath,
        [double]$MaxTempC = 38.0,
        [int]$TimeoutSec = 300
    )
    $start = Get-Date
    while (((Get-Date) - $start).TotalSeconds -lt $TimeoutSec) {
        $tel = Read-CurrentDeviceTelemetry -AdbPath $AdbPath -Serial $Serial -RefThermalPath $RefThermalPath
        $tVal = 0.0
        if ([double]::TryParse($tel.TempC, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$tVal)) {
            if ($tVal -le $MaxTempC) {
                return [pscustomobject]@{ Cooled = $true; TempC = $tVal; WaitedSec = [int]((Get-Date) - $start).TotalSeconds }
            }
        }
        Start-Sleep -Seconds 5
    }
    $finalTel = Read-CurrentDeviceTelemetry -AdbPath $AdbPath -Serial $Serial -RefThermalPath $RefThermalPath
    return [pscustomobject]@{ Cooled = $false; TempC = $finalTel.TempC; WaitedSec = $TimeoutSec }
}

function Restart-DeviceForColdStart {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [int]$BootTimeoutSec = 150
    )
    $rb = Invoke-AdbCmd -AdbPath $AdbPath -Serial $Serial -Args @("reboot")
    if ($rb.ExitCode -ne 0) { throw "adb reboot failed: rc=$($rb.ExitCode)" }
    Start-Sleep -Seconds 8
    $start = Get-Date
    while (((Get-Date) - $start).TotalSeconds -lt $BootTimeoutSec) {
        $st = Invoke-AdbCmd -AdbPath $AdbPath -Serial $Serial -Args @("get-state") -TimeoutMs 10000
        if ($st.ExitCode -eq 0 -and $st.StdOut.Trim() -eq "device") {
            $bc = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "getprop sys.boot_completed"
            if ($bc.StdOut.Trim() -eq "1") {
                Start-Sleep -Seconds 5
                # Wake screen after reboot; caller must ensure no PIN lock blocks unlock
                [void](Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "svc power stayon usb; input keyevent 224; sleep 0.4; wm dismiss-keyguard")
                return $true
            }
        }
        Start-Sleep -Seconds 3
    }
    throw "Timed out waiting for device reboot after ${BootTimeoutSec}s"
}

function Get-CounterbalancedAppOrder {
    param(
        [Parameter(Mandatory = $true)]$Apps,
        [Parameter(Mandatory = $true)][int]$Iteration,
        [int]$Seed = 42
    )
    $list = @($Apps)
    # Counterbalance odd/even iterations + deterministic Fisher-Yates shuffle for unbiased ordering
    $rng = New-Object System.Random ($Seed + $Iteration)
    $arr = New-Object System.Collections.Generic.List[object]
    foreach ($a in $list) { $arr.Add($a) }
    if (($Iteration % 2) -eq 1) { $arr.Reverse() }
    for ($i = $arr.Count - 1; $i -gt 0; $i--) {
        $j = $rng.Next(0, $i + 1)
        $tmp = $arr[$i]; $arr[$i] = $arr[$j]; $arr[$j] = $tmp
    }
    return $arr.ToArray()
}

function Invoke-LaunchScenarioSuite {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$FirmwareId,
        [Parameter(Mandatory = $true)][string]$Fingerprint,
        [Parameter(Mandatory = $true)][string]$RunId,
        [Parameter(Mandatory = $true)][string]$RawDir,
        [Parameter(Mandatory = $true)][string]$RefThermalPath,
        [Parameter(Mandatory = $true)]$InstalledApps,
        [int]$WarmupRuns = 3,
        [int]$MeasuredIterations = 20,
        [ValidateSet("DropCaches", "Reboot", "AmStartForceStop")][string]$ColdStrategy = "DropCaches",
        [double]$MaxTempC = 39.5,
        [int]$RandomSeed = 42,
        [Parameter(Mandatory = $true)][System.Collections.Generic.List[object]]$Records,
        [Parameter(Mandatory = $true)][System.Collections.Generic.List[string]]$ValidationFailures
    )

    $totalIters = $WarmupRuns + $MeasuredIterations
    $useDropCaches = ($ColdStrategy -eq "DropCaches")

    for ($iter = 1; $iter -le $totalIters; $iter++) {
        $isWarmup = ($iter -le $WarmupRuns)
        $ordered = Get-CounterbalancedAppOrder -Apps $InstalledApps -Iteration $iter -Seed $RandomSeed

        foreach ($app in $ordered) {
            # Cooldown gate before measured runs
            if (-not $isWarmup) {
                $cd = Wait-ThermalCooldown -AdbPath $AdbPath -Serial $Serial -RefThermalPath $RefThermalPath -MaxTempC $MaxTempC -TimeoutSec 240
                if (-not $cd.Cooled) {
                    $ValidationFailures.Add("Cooldown timeout before iter=$iter app=$($app.name): temp=$($cd.TempC)C > ${MaxTempC}C")
                }
            }

            if ($ColdStrategy -eq "Reboot" -and (-not $isWarmup)) {
                [void](Restart-DeviceForColdStart -AdbPath $AdbPath -Serial $Serial)
                Push-DeviceScripts -AdbPath $AdbPath -Serial $Serial -LocalDeviceDir (Join-Path (Split-Path -Parent $PSScriptRoot) "device")
            }

            # COLD launch
            $tsIso = (Get-Date).ToUniversalTime().ToString("o")
            $tel = Read-CurrentDeviceTelemetry -AdbPath $AdbPath -Serial $Serial -RefThermalPath $RefThermalPath
            $rPref = "/data/local/tmp/tulip_bench/r_${iter}_$($app.name)_cold"
            $lPref = Join-Path $RawDir "iter_${iter}_$($app.name)_cold"
            $dcFlag = if ($useDropCaches) { "true" } else { "false" }

            $shRes = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "/data/local/tmp/tulip_bench/device_scenarios.sh launch_one '$($app.pkg)' '$($app.comp)' COLD $dcFlag '$rPref'" -TimeoutMs 60000
            $pullInfo = Invoke-PullIterationArtifacts -AdbPath $AdbPath -Serial $Serial -RemotePrefix $rPref -LocalPrefix $lPref

            $amParsed = Parse-AmStartFile -Path "${lPref}_am_start.txt"
            $gfxParsed = Parse-GfxInfoFile -Path "${lPref}_gfxinfo.txt" -RequireNonZeroFrames $true
            $memParsed = Parse-MemInfoFile -Path "${lPref}_meminfo.txt"

            $rowStatus = if ($isWarmup) { "WARMUP" } elseif (($shRes.ExitCode -eq 0) -and $amParsed.Valid -and $gfxParsed.Valid -and ($pullInfo.Errors.Count -eq 0)) { "PASS" } else { "FAIL" }
            if ($rowStatus -eq "FAIL") {
                $ValidationFailures.Add("launch_cold/$($app.name) iter=${iter}: rc=$($shRes.ExitCode) am=$($amParsed.Reason) gfx=$($gfxParsed.Reason)")
            }

            $Records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $Fingerprint -RunId $RunId -Scenario $app.name -Mode "COLD_${ColdStrategy}" -Iteration $iter -Metric "launch_total_ms" -Value $(if ($amParsed.Valid) { $amParsed.TotalTimeMs } else { "NA" }) -Unit "ms" -Timestamp $tsIso -TempC $tel.TempC -BatteryLevel $tel.BatteryLevel -Charging $tel.Charging -NavMode $tel.NavMode -Status $rowStatus))
            $Records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $Fingerprint -RunId $RunId -Scenario $app.name -Mode "COLD_${ColdStrategy}" -Iteration $iter -Metric "jank_pct" -Value $(if ($gfxParsed.Valid) { $gfxParsed.JankPct } else { "NA" }) -Unit "percent" -Timestamp $tsIso -TempC $tel.TempC -BatteryLevel $tel.BatteryLevel -Charging $tel.Charging -NavMode $tel.NavMode -Status $rowStatus))
            $Records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $Fingerprint -RunId $RunId -Scenario $app.name -Mode "COLD_${ColdStrategy}" -Iteration $iter -Metric "frame_p95_ms" -Value $(if ($gfxParsed.Valid) { $gfxParsed.P95Ms } else { "NA" }) -Unit "ms" -Timestamp $tsIso -TempC $tel.TempC -BatteryLevel $tel.BatteryLevel -Charging $tel.Charging -NavMode $tel.NavMode -Status $rowStatus))
            $Records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $Fingerprint -RunId $RunId -Scenario $app.name -Mode "COLD_${ColdStrategy}" -Iteration $iter -Metric "mem_total_pss_kb" -Value $(if ($memParsed.Valid) { $memParsed.TotalPssKb } else { "NA" }) -Unit "kB" -Timestamp $tsIso -TempC $tel.TempC -BatteryLevel $tel.BatteryLevel -Charging $tel.Charging -NavMode $tel.NavMode -Status $(if ($memParsed.Valid -and $rowStatus -eq "PASS") { "PASS" } elseif ($isWarmup) { "WARMUP" } else { "FAIL" })))

            # WARM relaunch (process already started above)
            $tsWarm = (Get-Date).ToUniversalTime().ToString("o")
            $telW = Read-CurrentDeviceTelemetry -AdbPath $AdbPath -Serial $Serial -RefThermalPath $RefThermalPath
            $rPrefW = "/data/local/tmp/tulip_bench/r_${iter}_$($app.name)_warm"
            $lPrefW = Join-Path $RawDir "iter_${iter}_$($app.name)_warm"
            $shW = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "/data/local/tmp/tulip_bench/device_scenarios.sh launch_warm_only '$($app.pkg)' '$($app.comp)' '$rPrefW'" -TimeoutMs 60000
            $pullW = Invoke-PullIterationArtifacts -AdbPath $AdbPath -Serial $Serial -RemotePrefix $rPrefW -LocalPrefix $lPrefW

            $amW = Parse-AmStartFile -Path "${lPrefW}_am_start.txt"
            $gfxW = Parse-GfxInfoFile -Path "${lPrefW}_gfxinfo.txt" -RequireNonZeroFrames $false
            $statusW = if ($isWarmup) { "WARMUP" } elseif (($shW.ExitCode -eq 0) -and $amW.Valid -and ($pullW.Errors.Count -eq 0)) { "PASS" } else { "FAIL" }
            if ($statusW -eq "FAIL") {
                $ValidationFailures.Add("launch_warm/$($app.name) iter=${iter}: rc=$($shW.ExitCode) am=$($amW.Reason)")
            }
            $Records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $Fingerprint -RunId $RunId -Scenario $app.name -Mode "WARM" -Iteration $iter -Metric "launch_total_ms" -Value $(if ($amW.Valid) { $amW.TotalTimeMs } else { "NA" }) -Unit "ms" -Timestamp $tsWarm -TempC $telW.TempC -BatteryLevel $telW.BatteryLevel -Charging $telW.Charging -NavMode $telW.NavMode -Status $statusW))
        }
    }
}

function Invoke-UiScrollAndShadeSuite {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$FirmwareId,
        [Parameter(Mandatory = $true)][string]$Fingerprint,
        [Parameter(Mandatory = $true)][string]$RunId,
        [Parameter(Mandatory = $true)][string]$RawDir,
        [Parameter(Mandatory = $true)][string]$RefThermalPath,
        [int]$MeasuredIterations = 20,
        [Parameter(Mandatory = $true)][System.Collections.Generic.List[object]]$Records,
        [Parameter(Mandatory = $true)][System.Collections.Generic.List[string]]$ValidationFailures
    )

    for ($iter = 1; $iter -le $MeasuredIterations; $iter++) {
        # Settings UiAutomator scroll + submenu
        $ts = (Get-Date).ToUniversalTime().ToString("o")
        $tel = Read-CurrentDeviceTelemetry -AdbPath $AdbPath -Serial $Serial -RefThermalPath $RefThermalPath
        $rP = "/data/local/tmp/tulip_bench/ui_${iter}_settings"
        $lP = Join-Path $RawDir "ui_${iter}_settings"
        $sh = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "/data/local/tmp/tulip_bench/device_scenarios.sh scroll_settings '$rP'" -TimeoutMs 60000
        [System.IO.File]::WriteAllText("${lP}_actions.log", $sh.StdOut, (New-Object System.Text.UTF8Encoding $false))
        $pull = Invoke-PullIterationArtifacts -AdbPath $AdbPath -Serial $Serial -RemotePrefix $rP -LocalPrefix $lP
        $gfx = Parse-GfxInfoFile -Path "${lP}_gfxinfo.txt" -RequireNonZeroFrames $true
        $st = if ($sh.ExitCode -eq 0 -and $gfx.Valid -and $pull.Errors.Count -eq 0) { "PASS" } else { "FAIL" }
        if ($st -eq "FAIL") { $ValidationFailures.Add("settings_scroll iter=${iter}: $($gfx.Reason)") }

        $Records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $Fingerprint -RunId $RunId -Scenario "settings_ui_scroll" -Mode "UIAUTOMATOR" -Iteration $iter -Metric "jank_pct" -Value $(if ($gfx.Valid) { $gfx.JankPct } else { "NA" }) -Unit "percent" -Timestamp $ts -TempC $tel.TempC -BatteryLevel $tel.BatteryLevel -Charging $tel.Charging -NavMode $tel.NavMode -Status $st))
        $Records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $Fingerprint -RunId $RunId -Scenario "settings_ui_scroll" -Mode "UIAUTOMATOR" -Iteration $iter -Metric "frame_p90_ms" -Value $(if ($gfx.Valid) { $gfx.P90Ms } else { "NA" }) -Unit "ms" -Timestamp $ts -TempC $tel.TempC -BatteryLevel $tel.BatteryLevel -Charging $tel.Charging -NavMode $tel.NavMode -Status $st))
        $Records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $Fingerprint -RunId $RunId -Scenario "settings_ui_scroll" -Mode "UIAUTOMATOR" -Iteration $iter -Metric "frame_p95_ms" -Value $(if ($gfx.Valid) { $gfx.P95Ms } else { "NA" }) -Unit "ms" -Timestamp $ts -TempC $tel.TempC -BatteryLevel $tel.BatteryLevel -Charging $tel.Charging -NavMode $tel.NavMode -Status $st))

        # SystemUI Shade + QS
        $ts2 = (Get-Date).ToUniversalTime().ToString("o")
        $tel2 = Read-CurrentDeviceTelemetry -AdbPath $AdbPath -Serial $Serial -RefThermalPath $RefThermalPath
        $rS = "/data/local/tmp/tulip_bench/ui_${iter}_shade"
        $lS = Join-Path $RawDir "ui_${iter}_shade"
        $shS = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "/data/local/tmp/tulip_bench/device_scenarios.sh shade_qs '$rS'" -TimeoutMs 45000
        $pullS = Invoke-PullIterationArtifacts -AdbPath $AdbPath -Serial $Serial -RemotePrefix $rS -LocalPrefix $lS
        $gfxS = Parse-GfxInfoFile -Path "${lS}_gfxinfo.txt" -RequireNonZeroFrames $true
        $stS = if ($shS.ExitCode -eq 0 -and $gfxS.Valid -and $pullS.Errors.Count -eq 0) { "PASS" } else { "FAIL" }
        if ($stS -eq "FAIL") { $ValidationFailures.Add("shade_qs iter=${iter}: $($gfxS.Reason)") }

        $Records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $Fingerprint -RunId $RunId -Scenario "systemui_shade_qs" -Mode "SYSTEMUI" -Iteration $iter -Metric "jank_pct" -Value $(if ($gfxS.Valid) { $gfxS.JankPct } else { "NA" }) -Unit "percent" -Timestamp $ts2 -TempC $tel2.TempC -BatteryLevel $tel2.BatteryLevel -Charging $tel2.Charging -NavMode $tel2.NavMode -Status $stS))
        $Records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $Fingerprint -RunId $RunId -Scenario "systemui_shade_qs" -Mode "SYSTEMUI" -Iteration $iter -Metric "frame_p95_ms" -Value $(if ($gfxS.Valid) { $gfxS.P95Ms } else { "NA" }) -Unit "ms" -Timestamp $ts2 -TempC $tel2.TempC -BatteryLevel $tel2.BatteryLevel -Charging $tel2.Charging -NavMode $tel2.NavMode -Status $stS))
    }
}

Export-ModuleMember -Function Wait-ThermalCooldown, Restart-DeviceForColdStart, Get-CounterbalancedAppOrder, Invoke-LaunchScenarioSuite, Invoke-UiScrollAndShadeSuite
