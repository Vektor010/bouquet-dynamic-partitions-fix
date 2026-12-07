<#
.SYNOPSIS
    Evidence-grade Android firmware comparison benchmark orchestrator for Xiaomi Redmi Note 6 Pro (tulip).
.DESCRIPTION
    Modular workflow: Preconditions -> InitialSettingsSnapshot -> EnvSnapshot -> TempLogger(1Hz) ->
    Randomized/Counterbalanced N>=20 Scenarios -> Perfetto Capture & Pull -> RAM Pressure ->
    Sustained 10-20min Thermal Load -> Validation -> Verified Restore in finally -> Manifest Export.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$FirmwareId,
    [string]$Serial = "6357460b",
    [string]$OutRoot = "",
    [int]$Iterations = 20,
    [int]$WarmupRuns = 3,
    [ValidateSet("DropCaches", "Reboot", "AmStartForceStop")][string]$ColdStrategy = "DropCaches",
    [double]$MaxStartTempC = 38.5,
    [int]$MinBatteryPct = 30,
    [int]$MaxBatteryPct = 98,
    [switch]$AllowCharging,
    [switch]$AllowNonStockExperiment,
    [switch]$EnforceStockScales,
    [int]$RamPressureMb = 768,
    [int]$ThermalDurationSec = 900,
    [switch]$SkipRamPressure,
    [switch]$SkipSustainedThermal,
    [switch]$SkipPerfetto,
    [int]$RandomSeed = 42
)

$ErrorActionPreference = "Stop"
$BenchRoot = $PSScriptRoot
$WorkspaceRoot = Split-Path -Parent (Split-Path -Parent $BenchRoot)
if (-not $OutRoot) { $OutRoot = Join-Path $WorkspaceRoot "logs\bench_runs" }

Import-Module (Join-Path $BenchRoot "host\Invoke-AdbSafe.psm1") -Force -DisableNameChecking
Import-Module (Join-Path $BenchRoot "host\Preconditions.psm1") -Force -DisableNameChecking
Import-Module (Join-Path $BenchRoot "host\EnvSnapshot.psm1") -Force -DisableNameChecking
Import-Module (Join-Path $BenchRoot "host\Validation.psm1") -Force -DisableNameChecking
Import-Module (Join-Path $BenchRoot "host\Collectors.psm1") -Force -DisableNameChecking
Import-Module (Join-Path $BenchRoot "host\Scenarios.psm1") -Force -DisableNameChecking
Import-Module (Join-Path $BenchRoot "host\Restore.psm1") -Force -DisableNameChecking

$Adb = Resolve-AdbPath -WorkspaceRoot $WorkspaceRoot
$runId = "{0}_{1}" -f ($FirmwareId -replace '[^A-Za-z0-9._-]', '_'), (Get-Date -Format "yyyyMMdd_HHmmss")
$RunDir = Join-Path $OutRoot $runId
$RawDir = Join-Path $RunDir "raw"
$TracesDir = Join-Path $RunDir "traces"
New-Item -ItemType Directory -Force -Path $RunDir, $RawDir, $TracesDir | Out-Null

# Verify device connectivity without trusting $ErrorActionPreference
$stCheck = Invoke-AdbCmd -AdbPath $Adb -Serial $Serial -Args @("get-state")
if ($stCheck.ExitCode -ne 0 -or $stCheck.StdOut.Trim() -ne "device") {
    throw "Target device '$Serial' is not ready in ADB 'device' mode (rc=$($stCheck.ExitCode) out=$($stCheck.StdOut))."
}

$AppCatalog = @(
    @{ name = "Settings"; pkg = "com.android.settings"; comp = "com.android.settings/.Settings" },
    @{ name = "Contacts"; pkg = "com.android.contacts"; comp = "com.android.contacts/.activities.PeopleActivity" },
    @{ name = "DeskClock"; pkg = "com.android.deskclock"; comp = "com.android.deskclock/.DeskClock" },
    @{ name = "Calculator"; pkg = "com.android.calculator2"; comp = "com.android.calculator2/.Calculator" },
    @{ name = "Files"; pkg = "com.android.documentsui"; comp = "com.android.documentsui/.LauncherActivity" },
    @{ name = "Camera"; pkg = "org.lineageos.aperture"; comp = "org.lineageos.aperture/.CameraLauncher" }
)

$records = New-Object 'System.Collections.Generic.List[object]'
$validationFailures = New-Object 'System.Collections.Generic.List[string]'
$initialSettings = $null
$restoreResult = $null
$precond = $null
$envSnap = $null
$perfettoRes = $null
$tempPullRes = $null

$manifest = [ordered]@{
    schema_version       = "1.0"
    run_id               = $runId
    firmware_id          = $FirmwareId
    started_at_utc       = (Get-Date).ToUniversalTime().ToString("o")
    finished_at_utc      = $null
    methodology          = [ordered]@{
        iterations           = $Iterations
        warmup_runs          = $WarmupRuns
        cold_strategy        = $ColdStrategy
        randomized_order     = $true
        random_seed          = $RandomSeed
        max_start_temp_c     = $MaxStartTempC
        ram_pressure_mb      = $RamPressureMb
        thermal_duration_sec = $ThermalDurationSec
    }
    experiment_variables = [ordered]@{
        allow_charging            = [bool]$AllowCharging
        allow_nonstock_experiment = [bool]$AllowNonStockExperiment
        enforced_stock_scales     = [bool]$EnforceStockScales
        notes                     = if ($AllowNonStockExperiment) { "Non-stock toggles explicitly permitted as experimental variable" } else { "Strict stock defaults required" }
    }
    preconditions        = $null
    environment          = $null
    artifacts            = [ordered]@{}
    unmeasurable_metrics = @(
        [ordered]@{ metric = "touch_to_photon_latency"; status = "NOT_MEASURED"; reason = "Requires external 240fps high-speed camera"; method = "docs/METHODOLOGY_AND_UNMEASURABLES.md#240fps-touch-to-photon" },
        [ordered]@{ metric = "display_mprt_and_pwm"; status = "NOT_MEASURED"; reason = "Requires oscilloscope/photodiode hardware"; method = "External photodiode" }
    )
    validation_summary   = [ordered]@{ total_records = 0; pass_count = 0; fail_count = 0; warmup_count = 0; failures = @() }
    restore_verification = $null
    overall_status       = "INCOMPLETE"
}

try {
    Write-Host "[1/8] Pushing device modules and saving exact initial device settings..."
    Push-DeviceScripts -AdbPath $Adb -Serial $Serial -LocalDeviceDir (Join-Path $BenchRoot "device")
    $initialSettings = Save-InitialDeviceSettings -AdbPath $Adb -Serial $Serial -OutJsonPath (Join-Path $RunDir "initial_settings.json")

    if ($EnforceStockScales) {
        [void](Invoke-AdbShellChecked -AdbPath $Adb -Serial $Serial -Command "settings put global window_animation_scale 1.0; settings put global transition_animation_scale 1.0; settings put global animator_duration_scale 1.0; settings put global disable_window_blurs 0")
    }
    # Keep screen awake during benchmark (stay_on_while_plugged_in will be verified restored in finally)
    [void](Invoke-AdbShellChecked -AdbPath $Adb -Serial $Serial -Command "svc power stayon usb")

    Write-Host "[2/8] Verifying strict preconditions (screen, keyguard, brightness, airplane, DND, battery, thermal, dexopt)..."
    $targetPkgs = ($AppCatalog | ForEach-Object { $_.pkg }) + @("com.android.systemui")
    $precond = Test-SessionPreconditions -AdbPath $Adb -Serial $Serial `
        -OutFile (Join-Path $RawDir "preconditions.txt") `
        -MinBatteryPct $MinBatteryPct -MaxBatteryPct $MaxBatteryPct `
        -MaxStartTempC $MaxStartTempC -AllowCharging ([bool]$AllowCharging) `
        -AllowNonStockExperiment ([bool]$AllowNonStockExperiment) `
        -TargetPackages $targetPkgs

    $manifest.preconditions = [ordered]@{
        passed     = $precond.Passed
        fail_count = $precond.FailCount
        warn_count = $precond.WarnCount
        gates      = $precond.Gates
    }
    if (-not $precond.Passed) {
        $manifest.overall_status = "ABORTED_PRECONDITIONS"
        throw "Preconditions failed ($($precond.FailCount) failures). Inspect $($precond.OutputFile)"
    }

    Write-Host "[3/8] Capturing Environment Snapshot & dynamic hardware topology..."
    $envSnap = Get-SessionEnvSnapshot -AdbPath $Adb -Serial $Serial `
        -OutTxtPath (Join-Path $RawDir "env_snapshot.txt") `
        -OutJsonPath (Join-Path $RunDir "env_snapshot.json") `
        -TargetPackages $targetPkgs
    $manifest.environment = $envSnap

    $fingerprint = "$($envSnap.identity.'ro.build.fingerprint')"
    $refThermalPath = "$($envSnap.ref_thermal_zone.path)"
    if ($refThermalPath -eq "MISSING" -or [string]::IsNullOrWhiteSpace($refThermalPath)) {
        throw "No readable thermal zone discovered dynamically."
    }

    # Filter catalog to actually installed packages on this ROM; record missing ones as NOT_MEASURED
    $installedApps = @()
    foreach ($app in $AppCatalog) {
        $pkgMeta = $envSnap.packages | Where-Object { $_.name -eq $app.pkg } | Select-Object -First 1
        if ($pkgMeta -and $pkgMeta.installed -eq "true") {
            # Resolve actual launcher activity dynamically if present
            $compToUse = if ($pkgMeta.launcher -and $pkgMeta.launcher -ne "NA" -and $pkgMeta.launcher -notmatch "No activity") { $pkgMeta.launcher } else { $app.comp }
            $installedApps += @{ name = $app.name; pkg = $app.pkg; comp = $compToUse }
        } else {
            $Records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $fingerprint -RunId $RunId -Scenario $app.name -Mode "NONE" -Iteration 0 -Metric "package_installed" -Value "false" -Unit "bool" -Timestamp (Get-Date).ToUniversalTime().ToString("o") -TempC "NA" -BatteryLevel "NA" -Charging "NA" -NavMode $envSnap.identity.navigation_mode -Status "NOT_MEASURED"))
        }
    }
    if ($installedApps.Count -eq 0) {
        throw "No target apps from AppCatalog are installed on this device."
    }

    Write-Host "[4/8] Starting background 1 Hz temperature/CPU/GPU logger..."
    [void](Start-DeviceTempLogger -AdbPath $Adb -Serial $Serial -IntervalSec 1)

    Write-Host "[5/8] Running counterbalanced N=$Iterations (+$WarmupRuns warmup) Cold/Warm launches & UI scroll/shade..."
    Invoke-LaunchScenarioSuite -AdbPath $Adb -Serial $Serial -FirmwareId $FirmwareId -Fingerprint $fingerprint -RunId $RunId `
        -RawDir $RawDir -RefThermalPath $refThermalPath -InstalledApps $installedApps `
        -WarmupRuns $WarmupRuns -MeasuredIterations $Iterations -ColdStrategy $ColdStrategy `
        -MaxTempC ($MaxStartTempC + 1.5) -RandomSeed $RandomSeed -Records $records -ValidationFailures $validationFailures

    Invoke-UiScrollAndShadeSuite -AdbPath $Adb -Serial $Serial -FirmwareId $FirmwareId -Fingerprint $fingerprint -RunId $RunId `
        -RawDir $RawDir -RefThermalPath $refThermalPath -MeasuredIterations $Iterations `
        -Records $records -ValidationFailures $validationFailures

    if (-not $SkipPerfetto) {
        Write-Host "[6/8] Capturing Perfetto trace (FrameTimeline + sched + binder + lmkd + gfx/view/memory) & pulling to PC..."
        $traceLocal = Join-Path $TracesDir "${runId}.perfetto-trace"
        $perfettoRes = Invoke-PerfettoTraceCapture -AdbPath $Adb -Serial $Serial -LocalTracePath $traceLocal -LocalLogPath (Join-Path $RawDir "perfetto_run.log") -DurationMs 8000
        $manifest.artifacts["perfetto_trace"] = $perfettoRes
        if ($perfettoRes.Status -ne "PASS") {
            $validationFailures.Add("Perfetto trace failed: $($perfettoRes.Reason)")
        }
    }

    if (-not $SkipRamPressure) {
        Write-Host "[7/8] Running controlled RAM pressure (${RamPressureMb} MiB) + PSI/ZRAM/lmkd check..."
        $telR = Read-CurrentDeviceTelemetry -AdbPath $Adb -Serial $Serial -RefThermalPath $refThermalPath
        $rRam = "/data/local/tmp/tulip_bench/ram_pressure"
        $lRam = Join-Path $RawDir "ram_pressure"
        $shRam = Invoke-AdbShellChecked -AdbPath $Adb -Serial $Serial -Command "/data/local/tmp/tulip_bench/device_scenarios.sh ram_pressure $RamPressureMb '$rRam'" -TimeoutMs 90000
        [System.IO.File]::WriteAllText("${lRam}_summary.txt", $shRam.StdOut, (New-Object System.Text.UTF8Encoding $false))
        [void](Invoke-PullIterationArtifacts -AdbPath $Adb -Serial $Serial -RemotePrefix $rRam -LocalPrefix $lRam)

        $actualMb = "NA"; $lmkdKills = "NA"
        if ($shRam.StdOut -match 'actual_rss_mb=(\d+)') { $actualMb = $Matches[1] }
        if ($shRam.StdOut -match 'lmkd_log_kills=(\d+)') { $lmkdKills = $Matches[1] }
        $ramStatus = if ($shRam.ExitCode -eq 0 -and $actualMb -ne "NA") { "PASS" } else { "FAIL" }
        if ($ramStatus -eq "FAIL") { $validationFailures.Add("ram_pressure failed: rc=$($shRam.ExitCode) actual_rss_mb=$actualMb") }
        $records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $fingerprint -RunId $RunId -Scenario "ram_pressure_${RamPressureMb}mb" -Mode "CONTROLLED_RSS" -Iteration 1 -Metric "allocated_rss_mb" -Value $actualMb -Unit "MiB" -Timestamp (Get-Date).ToUniversalTime().ToString("o") -TempC $telR.TempC -BatteryLevel $telR.BatteryLevel -Charging $telR.Charging -NavMode $telR.NavMode -Status $ramStatus))
        $records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $Fingerprint -RunId $RunId -Scenario "ram_pressure_${RamPressureMb}mb" -Mode "CONTROLLED_RSS" -Iteration 1 -Metric "lmkd_kills" -Value $lmkdKills -Unit "count" -Timestamp (Get-Date).ToUniversalTime().ToString("o") -TempC $telR.TempC -BatteryLevel $telR.BatteryLevel -Charging $telR.Charging -NavMode $telR.NavMode -Status $ramStatus))
    }

    if (-not $SkipSustainedThermal) {
        Write-Host "[8/8] Running sustained thermal load (${ThermalDurationSec}s)..."
        $telT = Read-CurrentDeviceTelemetry -AdbPath $Adb -Serial $Serial -RefThermalPath $refThermalPath
        $rTh = "/data/local/tmp/tulip_bench/thermal_sustained"
        $lTh = Join-Path $RawDir "thermal_sustained"
        $shTh = Invoke-AdbShellChecked -AdbPath $Adb -Serial $Serial -Command "/data/local/tmp/tulip_bench/device_scenarios.sh thermal_sustained $ThermalDurationSec 5 '$rTh'" -TimeoutMs (($ThermalDurationSec + 120) * 1000)
        [System.IO.File]::WriteAllText("${lTh}_summary.txt", $shTh.StdOut, (New-Object System.Text.UTF8Encoding $false))
        $pTh = Invoke-PullIterationArtifacts -AdbPath $Adb -Serial $Serial -RemotePrefix $rTh -LocalPrefix $lTh
        $thStatus = if ($shTh.ExitCode -eq 0 -and (Test-Path "${lTh}_thermal_sustained.csv")) { "PASS" } else { "FAIL" }
        if ($thStatus -eq "FAIL") { $validationFailures.Add("thermal_sustained failed: rc=$($shTh.ExitCode)") }
        $records.Add((New-MeasurementRecord -FirmwareId $FirmwareId -Fingerprint $fingerprint -RunId $RunId -Scenario "thermal_sustained" -Mode "SUSTAINED_CPU" -Iteration 1 -Metric "duration_s" -Value $ThermalDurationSec -Unit "s" -Timestamp (Get-Date).ToUniversalTime().ToString("o") -TempC $telT.TempC -BatteryLevel $telT.BatteryLevel -Charging $telT.Charging -NavMode $telT.NavMode -Status $thStatus))
    }
} finally {
    Write-Host "[FINALLY] Stopping 1 Hz temp logger, pulling trace, and verifying settings restoration..."
    try {
        $tempPullRes = Stop-AndPullTempLogger -AdbPath $Adb -Serial $Serial -LocalCsv (Join-Path $RunDir "temp_trace_1hz.csv")
        $manifest.artifacts["temp_trace_1hz"] = $tempPullRes
    } catch {
        $validationFailures.Add("Failed stopping/pulling 1 Hz temp trace: $_")
    }

    if ($null -ne $initialSettings) {
        $restoreResult = Restore-AndVerifyDeviceSettings -AdbPath $Adb -Serial $Serial -InitialSettings $initialSettings
        $manifest.restore_verification = $restoreResult
        if (-not $restoreResult.overall_verified) {
            $validationFailures.Add("Settings restoration verification FAILED; check manifest restore_verification.checks")
        }
    }

    $csvPath = Join-Path $RunDir "measurements.csv"
    $jsonPath = Join-Path $RunDir "measurements.json"
    Export-Measurements -Records $records -CsvPath $csvPath -JsonPath $jsonPath
    $manifest.artifacts["measurements_csv"] = $csvPath
    $manifest.artifacts["measurements_json"] = $jsonPath

    $passCnt = @($records | Where-Object { $_.status -eq "PASS" }).Count
    $failCnt = @($records | Where-Object { $_.status -eq "FAIL" }).Count
    $warmCnt = @($records | Where-Object { $_.status -eq "WARMUP" }).Count

    $manifest.validation_summary = [ordered]@{
        total_records = $records.Count
        pass_count    = $passCnt
        fail_count    = $failCnt
        warmup_count  = $warmCnt
        failures      = @($validationFailures)
    }
    if ($manifest.overall_status -eq "INCOMPLETE") {
        $restoredOk = ($null -ne $restoreResult) -and $restoreResult.overall_verified
        $manifest.overall_status = if (($failCnt -eq 0) -and ($validationFailures.Count -eq 0) -and $restoredOk) { "PASS" } else { "FAIL_WITH_FINDINGS" }
    }
    $manifest.finished_at_utc = (Get-Date).ToUniversalTime().ToString("o")

    [System.IO.File]::WriteAllText((Join-Path $RunDir "manifest.json"), ($manifest | ConvertTo-Json -Depth 8), (New-Object System.Text.UTF8Encoding $false))
    Write-Host "[DONE] Run directory: $RunDir | overall_status=$($manifest.overall_status) | pass=$passCnt fail=$failCnt"
}
