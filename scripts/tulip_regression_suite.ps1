<#
.SYNOPSIS
    Repeatable firmware regression suite for Xiaomi Redmi Note 6 Pro (tulip).
.DESCRIPTION
    PowerShell 5.1 / 7 compatible regression runner with strict PASS/FAIL/UNKNOWN/INFO/SKIP gates,
    non-destructive camera media cleanup, initial settings snapshot & verified restoration in finally,
    dynamic thermal/cpufreq discovery, and UTF-8 (no BOM) output files.
    Exit codes: 0 = PASS, 1 = FAIL, 2 = UNKNOWN on required gate with -Strict, 3 = device/infra error.
#>
[CmdletBinding()]
param(
    [string]$Serial = "",
    [string]$OutBaseDir = "",
    [string]$GatesPath = "",
    [string]$BaselineDir = "",
    [switch]$RunThermalStress,
    [switch]$RunUiAndCamera,
    [switch]$ClearLogcat,
    [switch]$Strict,
    [switch]$StrictAvc,
    [int]$CooldownTimeoutSec = 180,
    [int]$StressDurationSec = 60,
    [int]$StressSampleIntervalSec = 5
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ScriptVersion = "2.0.0"
$ScriptDir = $PSScriptRoot
$RootDir = Split-Path -Parent $ScriptDir
if (-not $OutBaseDir) {
    $OutBaseDir = Join-Path (Join-Path $RootDir "logs") "regression_runs"
}
if (-not $GatesPath) {
    $GatesPath = Join-Path $ScriptDir "gates.json"
}

$Utf8NoBom = New-Object System.Text.UTF8Encoding $false

function Write-Utf8NoBom {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][AllowEmptyString()][string]$Content
    )
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        [void][System.IO.Directory]::CreateDirectory($parent)
    }
    [System.IO.File]::WriteAllText($Path, $Content, $Utf8NoBom)
}

function Resolve-AdbExecutable {
    $localAdb = [System.IO.Path]::GetFullPath((Join-Path $ScriptDir "..\adb\adb.exe"))
    if (Test-Path -LiteralPath $localAdb) { return $localAdb }
    $cmd = Get-Command "adb.exe" -ErrorAction SilentlyContinue
    if (-not $cmd) { $cmd = Get-Command "adb" -ErrorAction SilentlyContinue }
    if ($cmd) { return $cmd.Source }
    return $null
}

function Invoke-Native {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][string[]]$Arguments,
        [int]$TimeoutMs = 120000
    )
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $FilePath
        $quotedArgs = foreach ($arg in $Arguments) {
            if ($arg -match '[\s"]') {
                '"' + ($arg -replace '(\\*)"', '$1$1\"') + '"'
            } else {
                $arg
            }
        }
        $psi.Arguments = ($quotedArgs -join " ")
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
        $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8

        $proc = New-Object System.Diagnostics.Process
        $proc.StartInfo = $psi
        [void]$proc.Start()

        $outTask = $proc.StandardOutput.ReadToEndAsync()
        $errTask = $proc.StandardError.ReadToEndAsync()

        $exited = $proc.WaitForExit($TimeoutMs)
        if (-not $exited) {
            try { $proc.Kill() } catch {}
            [void][System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask), 500)
            $stdOutPart = if ($outTask.IsCompleted) { $outTask.Result } else { "" }
            $stdErrPart = if ($errTask.IsCompleted) { $errTask.Result } else { "" }
            $mergedTimeout = ($stdOutPart + "`n" + $stdErrPart + "`n[TIMEOUT after ${TimeoutMs}ms]").Trim()
            return [pscustomobject]@{
                Code     = -1
                TimedOut = $true
                StdOut   = $stdOutPart
                StdErr   = $stdErrPart
                Text     = $mergedTimeout
            }
        }

        [void][System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask), 1500)
        $stdOut = if ($outTask.IsCompleted) { $outTask.Result } else { "" }
        $stdErr = if ($errTask.IsCompleted) { $errTask.Result } else { "" }
        $parts = New-Object 'System.Collections.Generic.List[string]'
        if (-not [string]::IsNullOrEmpty($stdOut)) { $parts.Add($stdOut.TrimEnd("`r", "`n")) }
        if (-not [string]::IsNullOrEmpty($stdErr)) { $parts.Add($stdErr.TrimEnd("`r", "`n")) }

        return [pscustomobject]@{
            Code     = $proc.ExitCode
            TimedOut = $false
            StdOut   = $stdOut
            StdErr   = $stdErr
            Text     = ($parts -join "`n")
        }
    } finally {
        $ErrorActionPreference = $prevPref
    }
}

function Ensure-AdbServerStarted {
    param([string]$AdbExe)
    if ([string]::IsNullOrWhiteSpace($AdbExe)) { return }
    if (-not (Get-Process -Name "adb" -ErrorAction SilentlyContinue)) {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $AdbExe
        $psi.Arguments = "start-server"
        $psi.UseShellExecute = $true
        $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
        $p = [System.Diagnostics.Process]::Start($psi)
        if ($p) { [void]$p.WaitForExit(10000) }
    }
}

function Invoke-AdbRaw {
    param(
        [Parameter(Mandatory = $true)][string]$AdbExe,
        [string]$DeviceSerial = "",
        [Parameter(Mandatory = $true)][string[]]$Args,
        [int]$TimeoutMs = 120000
    )
    Ensure-AdbServerStarted -AdbExe $AdbExe
    $allArgs = New-Object 'System.Collections.Generic.List[string]'
    if (-not [string]::IsNullOrWhiteSpace($DeviceSerial)) {
        $allArgs.Add("-s")
        $allArgs.Add($DeviceSerial)
    }
    foreach ($a in $Args) { $allArgs.Add($a) }
    return (Invoke-Native -FilePath $AdbExe -Arguments $allArgs.ToArray() -TimeoutMs $TimeoutMs)
}

function Invoke-AdbShell {
    param(
        [Parameter(Mandatory = $true)][string]$AdbExe,
        [Parameter(Mandatory = $true)][string]$DeviceSerial,
        [Parameter(Mandatory = $true)][string]$Command,
        [int]$TimeoutMs = 120000
    )
    $marker = "__TULIP_RC__"
    $wrapped = "($Command) 2>&1; printf '\n${marker}=%d\n' `$?"
    $res = Invoke-AdbRaw -AdbExe $AdbExe -DeviceSerial $DeviceSerial -Args @("shell", $wrapped) -TimeoutMs $TimeoutMs
    $remoteRc = $null
    $keptLines = New-Object 'System.Collections.Generic.List[string]'
    foreach ($ln in ($res.Text -split "`r?`n")) {
        $m = [regex]::Match($ln, "^${marker}=(\d+)$")
        if ($m.Success) {
            $remoteRc = [int]$m.Groups[1].Value
        } else {
            $keptLines.Add($ln)
        }
    }
    $effectiveCode = if ($res.TimedOut) { -1 } elseif ($res.Code -ne 0) { $res.Code } elseif ($null -ne $remoteRc) { $remoteRc } else { 3 }
    return [pscustomobject]@{
        Code       = $effectiveCode
        AdbCode    = $res.Code
        RemoteCode = $remoteRc
        TimedOut   = $res.TimedOut
        Text       = ($keptLines -join "`n").TrimEnd("`r", "`n")
    }
}

function Push-AndRunDeviceSh {
    param(
        [Parameter(Mandatory = $true)][string]$AdbExe,
        [Parameter(Mandatory = $true)][string]$DeviceSerial,
        [Parameter(Mandatory = $true)][string]$ScriptContent,
        [Parameter(Mandatory = $true)][string]$RemoteName,
        [int]$TimeoutMs = 120000
    )
    $tempFile = Join-Path ([System.IO.Path]::GetTempPath()) ("tulip_{0}_{1}.sh" -f [guid]::NewGuid().ToString("N"), $RemoteName)
    $remotePath = "/data/local/tmp/${RemoteName}.sh"
    try {
        $lfContent = $ScriptContent -replace "`r`n", "`n"
        Write-Utf8NoBom -Path $tempFile -Content $lfContent
        $pushRes = Invoke-AdbRaw -AdbExe $AdbExe -DeviceSerial $DeviceSerial -Args @("push", $tempFile, $remotePath) -TimeoutMs 30000
        if ($pushRes.Code -ne 0) {
            return [pscustomobject]@{ Code = $pushRes.Code; Text = "adb push failed: $($pushRes.Text)" }
        }
        $runRes = Invoke-AdbShell -AdbExe $AdbExe -DeviceSerial $DeviceSerial -Command "chmod 755 '$remotePath' && '$remotePath'; rc=`$?; rm -f '$remotePath'; exit `$rc" -TimeoutMs $TimeoutMs
        return $runRes
    } finally {
        if (Test-Path -LiteralPath $tempFile) {
            Remove-Item -LiteralPath $tempFile -Force -ErrorAction SilentlyContinue
        }
    }
}

function Parse-AdbDevicesOutput {
    param([AllowEmptyString()][string]$RawOutput)
    $devices = New-Object 'System.Collections.Generic.List[object]'
    foreach ($line in ($RawOutput -split "`r?`n")) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed)) { continue }
        if ($trimmed -match '^List of devices attached' -or $trimmed -match '^\* daemon') { continue }
        $m = [regex]::Match($trimmed, '^([^\s]+)\s+(device|offline|unauthorized|recovery|sideload|bootloader|host)\b')
        if ($m.Success) {
            $devices.Add([pscustomobject]@{
                Id    = $m.Groups[1].Value
                State = $m.Groups[2].Value
            })
        }
    }
    return $devices.ToArray()
}

function Resolve-TargetDevice {
    param(
        [Parameter(Mandatory = $true)][string]$AdbExe,
        [string]$RequestedSerial = ""
    )
    $devOut = Invoke-AdbRaw -AdbExe $AdbExe -Args @("devices") -TimeoutMs 15000
    if ($devOut.Code -ne 0) {
        throw "adb devices failed (code=$($devOut.Code)): $($devOut.Text)"
    }
    $parsed = @(Parse-AdbDevicesOutput -RawOutput $devOut.Text)
    $online = @($parsed | Where-Object { $_.State -eq "device" })

    if (-not [string]::IsNullOrWhiteSpace($RequestedSerial)) {
        $exact = @($parsed | Where-Object { $_.Id -eq $RequestedSerial })
        if ($exact.Count -eq 0) {
            throw "Requested serial '$RequestedSerial' not found in adb devices output."
        }
        if ($exact[0].State -ne "device") {
            throw "Device '$RequestedSerial' is in state '$($exact[0].State)', expected 'device'."
        }
        return $exact[0].Id
    }

    if ($online.Count -eq 0) {
        $otherCount = $parsed.Count
        throw "No device in 'device' state detected (total listed entries: $otherCount)."
    }
    if ($online.Count -ge 2) {
        $ids = ($online | ForEach-Object { $_.Id }) -join ", "
        throw "Multiple ADB devices detected ($ids). Specify -Serial explicitly."
    }
    return $online[0].Id
}

function Parse-LogcatLines {
    param(
        [AllowEmptyCollection()][string[]]$Lines,
        [string[]]$CriticalPackages = @()
    )
    # threadtime format: MM-DD HH:MM:SS.mmm PID TID LEVEL TAG : MESSAGE
    $reThreadtime = '^\d{2}-\d{2}\s+\d{2}:\d{2}:\d{2}\.\d{3}\s+(\d+)\s+\d+\s+([VDIWEFA])\s+(.+?)\s*:\s*(.*)$'

    $avcCount = 0
    $perfErrCount = 0
    $perfDetails = New-Object 'System.Collections.Generic.List[string]'
    $sysSvcRegErrCount = 0
    $appOpErrCount = 0
    $fatalAllCount = 0
    $fatalCritCount = 0
    $fatalDetails = New-Object 'System.Collections.Generic.List[object]'

    $lineArr = @($Lines)
    for ($idx = 0; $idx -lt $lineArr.Length; $idx++) {
        $line = $lineArr[$idx]
        if ([string]::IsNullOrEmpty($line)) { continue }

        $m = [regex]::Match($line, $reThreadtime)
        $linePid = "unknown"; $level = ""; $tag = ""; $msg = $line
        if ($m.Success) {
            $linePid = $m.Groups[1].Value
            $level = $m.Groups[2].Value
            $tag = $m.Groups[3].Value
            $msg = $m.Groups[4].Value
        }

        if ($line -match 'avc:\s+denied') {
            $avcCount++
        }
        if ($msg -match 'Failed to write to node') {
            $perfErrCount++
            if ($perfDetails.Count -lt 25) {
                $perfDetails.Add("pid=${linePid} tag=${tag}: ${msg}")
            }
        }
        if ($level -eq 'E' -and $tag -eq 'SystemServiceRegistry') {
            $sysSvcRegErrCount++
        }
        if ($level -eq 'E' -and $tag -eq 'AppOpService') {
            $appOpErrCount++
        }
        if ($msg -match '^FATAL EXCEPTION') {
            $fatalAllCount++
            $procName = "unknown"
            $crashPid = $linePid
            $excType = ""
            # Inspect up to 4 following lines for Process: <pkg>, PID: <id>
            for ($k = 1; $k -le 4 -and ($idx + $k) -lt $lineArr.Length; $k++) {
                $nextLine = $lineArr[$idx + $k]
                $pm = [regex]::Match($nextLine, 'Process:\s*([^\s,]+),\s*PID:\s*(\d+)')
                if ($pm.Success) {
                    $procName = $pm.Groups[1].Value
                    $crashPid = $pm.Groups[2].Value
                } elseif (-not $excType -and $nextLine -match 'AndroidRuntime:\s*([A-Za-z0-9_.$]+(?:Exception|Error).*)') {
                    $excType = $nextLine
                }
            }
            $isCrit = $false
            foreach ($cp in $CriticalPackages) {
                if (-not [string]::IsNullOrWhiteSpace($cp) -and $procName -eq $cp) {
                    $isCrit = $true
                    break
                }
            }
            if ($isCrit) { $fatalCritCount++ }
            $fatalDetails.Add([pscustomobject]@{
                process     = $procName
                pid         = $crashPid
                tag         = $tag
                is_critical = $isCrit
                header      = $msg
            })
        }
    }

    return [pscustomobject]@{
        fatal_all_count             = $fatalAllCount
        fatal_critical_count        = $fatalCritCount
        avc_denied_count            = $avcCount
        libperfmgr_err_count        = $perfErrCount
        system_service_reg_err_count = $sysSvcRegErrCount
        appop_service_err_count     = $appOpErrCount
        fatal_details               = @($fatalDetails.ToArray())
        libperfmgr_samples          = @($perfDetails.ToArray())
    }
}

function Evaluate-Gate {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$Metric,
        $Value,
        $Threshold,
        [string]$Operator = "<=",
        [string]$Unit = "",
        [bool]$Required = $false,
        [string]$ForcedStatus = "",
        [string]$Comment = ""
    )
    if (-not [string]::IsNullOrWhiteSpace($ForcedStatus)) {
        return [pscustomobject]@{
            name      = $Name
            metric    = $Metric
            value     = if ($null -eq $Value) { $null } else { $Value }
            threshold = $Threshold
            operator  = $Operator
            unit      = $Unit
            required  = $Required
            status    = $ForcedStatus
            comment   = $Comment
        }
    }

    if ($null -eq $Threshold -or "$Threshold" -eq "") {
        $st = if ($Required) { "UNKNOWN" } else { "INFO" }
        return [pscustomobject]@{
            name      = $Name
            metric    = $Metric
            value     = $Value
            threshold = $null
            operator  = $Operator
            unit      = $Unit
            required  = $Required
            status    = $st
            comment   = if ($Comment) { "$Comment (no baseline threshold set)" } else { "No baseline threshold set" }
        }
    }

    if ($null -eq $Value -or "$Value" -eq "" -or "$Value" -eq "NA") {
        return [pscustomobject]@{
            name      = $Name
            metric    = $Metric
            value     = $Value
            threshold = $Threshold
            operator  = $Operator
            unit      = $Unit
            required  = $Required
            status    = "UNKNOWN"
            comment   = if ($Comment) { "$Comment (metric not collected)" } else { "Metric value missing" }
        }
    }

    $vNum = 0.0; $tNum = 0.0
    $isNum = [double]::TryParse("$Value", [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$vNum) -and
             [double]::TryParse("$Threshold", [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$tNum)

    $passed = $false
    if ($isNum) {
        switch ($Operator) {
            "==" { $passed = ($vNum -eq $tNum) }
            "<=" { $passed = ($vNum -le $tNum) }
            ">=" { $passed = ($vNum -ge $tNum) }
            default { throw "Unsupported gate operator: $Operator" }
        }
    } else {
        switch ($Operator) {
            "==" { $passed = ("$Value" -eq "$Threshold") }
            default { throw "Non-numeric comparison requires '==' operator (gate '$Name')" }
        }
    }

    return [pscustomobject]@{
        name      = $Name
        metric    = $Metric
        value     = $Value
        threshold = $Threshold
        operator  = $Operator
        unit      = $Unit
        required  = $Required
        status    = if ($passed) { "PASS" } else { "FAIL" }
        comment   = $Comment
    }
}

function ConvertTo-Celsius {
    param([AllowEmptyString()][string]$RawTemp)
    $t = 0.0
    if (-not [double]::TryParse($RawTemp.Trim(), [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$t)) {
        return $null
    }
    if ([Math]::Abs($t) -ge 1000.0) { return [Math]::Round($t / 1000.0, 2) }
    if ([Math]::Abs($t) -ge 150.0) { return [Math]::Round($t / 10.0, 2) }
    return [Math]::Round($t, 2)
}

function Add-ManifestStep {
    param(
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][System.Collections.Generic.List[object]]$Steps,
        [string]$Name,
        [int]$Code,
        [string]$Status,
        [datetime]$StartedAt,
        [datetime]$FinishedAt,
        [string[]]$CreatedFiles = @(),
        [string]$Note = ""
    )
    $Steps.Add([pscustomobject]@{
        name          = $Name
        code          = $Code
        status        = $Status
        started_at    = $StartedAt.ToUniversalTime().ToString("o")
        finished_at   = $FinishedAt.ToUniversalTime().ToString("o")
        created_files = @($CreatedFiles)
        note          = $Note
    })
}

# --- Initialize Run State ---
$runId = "reg_{0}" -f (Get-Date -Format "yyyyMMdd_HHmmss")
$RunDir = Join-Path $OutBaseDir $runId
$stepsList = New-Object 'System.Collections.Generic.List[object]'
$gatesResults = New-Object 'System.Collections.Generic.List[object]'
$createdFilesAll = New-Object 'System.Collections.Generic.List[string]'
$metrics = [ordered]@{}
$initialSettings = $null
$restoreVerification = $null
$adbExe = $null
$resolvedSerial = $null
$fatalInfraError = $null
$firmwareInfo = [ordered]@{}
$criticalPackages = @()

$manifest = [ordered]@{
    schema_version       = "1.0"
    script_version       = $ScriptVersion
    run_id               = $runId
    serial               = $null
    run_dir              = $RunDir
    started_at_utc       = (Get-Date).ToUniversalTime().ToString("o")
    finished_at_utc      = $null
    steps                = @()
    restore_verification = $null
    overall_exit_code    = 3
    error                = $null
}

$totalSteps = 2
if ($RunUiAndCamera) { $totalSteps++ }
if ($RunThermalStress) { $totalSteps++ }
$curStep = 0

[void][System.IO.Directory]::CreateDirectory($RunDir)

try {
    $adbExe = Resolve-AdbExecutable
    if (-not $adbExe) {
        throw "adb.exe was not found in ..\adb\ or PATH."
    }

    if (-not (Test-Path -LiteralPath $GatesPath)) {
        throw "Gates config not found: $GatesPath"
    }
    $gatesConfig = (Get-Content -LiteralPath $GatesPath -Raw -Encoding UTF8) | ConvertFrom-Json
    if ($null -eq $gatesConfig.gates) {
        throw "Invalid gates.json: missing 'gates' array."
    }
    if ($null -ne $gatesConfig.critical_packages) {
        $criticalPackages = @($gatesConfig.critical_packages | Where-Object { -not [string]::IsNullOrWhiteSpace("$_") })
    }

    # Optional BaselineDir override from prior baseline SUMMARY.json
    $baselineMap = @{}
    if (-not [string]::IsNullOrWhiteSpace($BaselineDir)) {
        $baseSummaryPath = Join-Path $BaselineDir "SUMMARY.json"
        if (-not (Test-Path -LiteralPath $baseSummaryPath)) {
            throw "Baseline SUMMARY.json not found in '$BaselineDir'."
        }
        $baseSummary = (Get-Content -LiteralPath $baseSummaryPath -Raw -Encoding UTF8) | ConvertFrom-Json
        foreach ($bg in @($baseSummary.gates)) {
            if ($null -ne $bg.value -and "$($bg.value)" -ne "" -and "$($bg.value)" -ne "NA") {
                $baselineMap["$($bg.metric)"] = $bg.value
            }
        }
    }

    $resolvedSerial = Resolve-TargetDevice -AdbExe $adbExe -RequestedSerial $Serial
    $manifest.serial = $resolvedSerial

    # Snapshot initial settings before changing anything on device (B2)
    $stInitStay = Invoke-AdbShell -AdbExe $adbExe -DeviceSerial $resolvedSerial -Command "settings get global stay_on_while_plugged_in"
    if ($stInitStay.Code -ne 0) {
        throw "Failed to snapshot stay_on_while_plugged_in (code=$($stInitStay.Code)): $($stInitStay.Text)"
    }
    $stInitPwr = Invoke-AdbShell -AdbExe $adbExe -DeviceSerial $resolvedSerial -Command "dumpsys power | grep -E 'mStayOnWhilePluggedIn|Wakefulness'"
    $initialSettings = [ordered]@{
        stay_on_while_plugged_in = $stInitStay.Text.Trim()
        power_state_snapshot     = $stInitPwr.Text.Trim()
    }

    # --- STEP 1: Firmware Identity, Baseline Sysfs & Full Logcat ---
    $curStep++
    $s1Start = Get-Date
    Write-Host ("[{0}/{1}] Collecting firmware identity, baseline diagnostics & full logcat..." -f $curStep, $totalSteps)

    $idSh = @'
#!/system/bin/sh
echo "RO_FINGERPRINT=$(getprop ro.build.fingerprint 2>&1 | tr -d '\r\n')"
echo "RO_SECURITY_PATCH=$(getprop ro.build.version.security_patch 2>&1 | tr -d '\r\n')"
echo "RO_DISPLAY_ID=$(getprop ro.build.display.id 2>&1 | tr -d '\r\n')"
echo "RO_PRODUCT_DEVICE=$(getprop ro.product.device 2>&1 | tr -d '\r\n')"
echo "UNAME_R=$(uname -r 2>&1 | tr -d '\r\n')"
echo "GETENFORCE=$(getenforce 2>&1 | tr -d '\r\n')"
echo "NAV_MODE=$(settings get secure navigation_mode 2>&1 | tr -d '\r\n')"
# VERIFY ON DEVICE: check toybox date + logcat -T timestamp format compatibility
echo "DEV_LOGCAT_START_TS=$(date +"%m-%d %H:%M:%S.000" 2>&1 | tr -d '\r\n')"
echo "ANIM_SCALES=$(settings get global window_animation_scale 2>&1)/$(settings get global transition_animation_scale 2>&1)/$(settings get global animator_duration_scale 2>&1)"
echo "DISABLE_WINDOW_BLURS=$(settings get global disable_window_blurs 2>&1)"
echo "=== THERMAL_ZONES_DISCOVERY ==="
for z in /sys/class/thermal/thermal_zone*; do
  [ -d "$z" ] || continue
  zn=$(basename "$z")
  zt=$(cat "${z}/type" 2>&1 | tr -d '\r\n')
  zv=$(cat "${z}/temp" 2>&1 | tr -d '\r\n')
  echo "TZ|name=${zn}|type=${zt}|raw=${zv}"
done
echo "=== COOLING_DEVICES_DISCOVERY ==="
for c in /sys/class/thermal/cooling_device*; do
  [ -d "$c" ] || continue
  cn=$(basename "$c")
  ct=$(cat "${c}/type" 2>&1 | tr -d '\r\n')
  cv=$(cat "${c}/cur_state" 2>&1 | tr -d '\r\n')
  echo "CDEV|name=${cn}|type=${ct}|cur=${cv}"
done
echo "=== CPU_POLICIES_DISCOVERY ==="
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  [ -d "$p" ] || continue
  pn=$(basename "$p")
  cc=$(cat "${p}/scaling_cur_freq" 2>&1 | tr -d '\r\n')
  cm=$(cat "${p}/scaling_max_freq" 2>&1 | tr -d '\r\n')
  cinfo=$(cat "${p}/cpuinfo_max_freq" 2>&1 | tr -d '\r\n')
  echo "POLICY|name=${pn}|cur=${cc}|max=${cm}|cpuinfo_max=${cinfo}"
done
echo "=== ANR_AND_TOMBSTONES ==="
ls_anr=$(ls -la /data/anr /data/tombstones 2>&1)
echo "ANR_RC=$?"
printf '%s\n' "$ls_anr"
'@
    $baseRes = Push-AndRunDeviceSh -AdbExe $adbExe -DeviceSerial $resolvedSerial -ScriptContent $idSh -RemoteName "tulip_base"
    if ($baseRes.Code -ne 0) {
        throw "Baseline discovery script failed (code=$($baseRes.Code)): $($baseRes.Text)"
    }
    $sysBasePath = Join-Path $RunDir "sys_baseline.txt"
    Write-Utf8NoBom -Path $sysBasePath -Content $baseRes.Text
    $createdFilesAll.Add($sysBasePath)

    $devLogcatStartTs = ""
    $anrAccessStatus = "PASS"
    $anrRcVal = 0
    foreach ($ln in ($baseRes.Text -split "`r?`n")) {
        $kv = [regex]::Match($ln, '^([A-Z0-9_]+)=(.*)$')
        if (-not $kv.Success) { continue }
        $kName = $kv.Groups[1].Value
        $kVal = $kv.Groups[2].Value
        switch ($kName) {
            "RO_FINGERPRINT"      { $firmwareInfo["fingerprint"] = $kVal }
            "RO_SECURITY_PATCH"   { $firmwareInfo["security_patch"] = $kVal }
            "RO_DISPLAY_ID"       { $firmwareInfo["display_id"] = $kVal }
            "RO_PRODUCT_DEVICE"   { $firmwareInfo["product_device"] = $kVal }
            "UNAME_R"             { $firmwareInfo["kernel"] = $kVal }
            "GETENFORCE"          { $firmwareInfo["selinux"] = $kVal }
            "NAV_MODE"            { $firmwareInfo["navigation_mode"] = $kVal }
            "DEV_LOGCAT_START_TS" { $devLogcatStartTs = $kVal }
            "ANR_RC"              { [void][int]::TryParse($kVal, [ref]$anrRcVal) }
        }
    }
    if ($anrRcVal -ne 0 -or $baseRes.Text -match 'Permission denied') {
        $anrAccessStatus = "LIMITED"
    }
    $metrics["anr_tombstones_access"] = $anrAccessStatus

    # Save full logcat unconditionally BEFORE optional clear (B3)
    $lcFullRes = Invoke-AdbRaw -AdbExe $adbExe -DeviceSerial $resolvedSerial -Args @("logcat", "-b", "all", "-d", "-v", "threadtime") -TimeoutMs 60000
    if ($lcFullRes.Code -ne 0) {
        throw "Failed capturing logcat_full (code=$($lcFullRes.Code)): $($lcFullRes.Text)"
    }
    $lcFullPath = Join-Path $RunDir "logcat_full.txt"
    Write-Utf8NoBom -Path $lcFullPath -Content $lcFullRes.Text
    $createdFilesAll.Add($lcFullPath)

    if ($ClearLogcat) {
        $clrRes = Invoke-AdbRaw -AdbExe $adbExe -DeviceSerial $resolvedSerial -Args @("logcat", "-c") -TimeoutMs 15000
        if ($clrRes.Code -ne 0) {
            throw "Failed clearing logcat via -ClearLogcat (code=$($clrRes.Code)): $($clrRes.Text)"
        }
        $tsRefresh = Invoke-AdbShell -AdbExe $adbExe -DeviceSerial $resolvedSerial -Command "date +'%m-%d %H:%M:%S.000'"
        if ($tsRefresh.Code -eq 0 -and -not [string]::IsNullOrWhiteSpace($tsRefresh.Text)) {
            $devLogcatStartTs = $tsRefresh.Text.Trim()
        }
    }

    Add-ManifestStep -Steps $stepsList -Name "baseline_and_identity" -Code 0 -Status "PASS" -StartedAt $s1Start -FinishedAt (Get-Date) -CreatedFiles @($sysBasePath, $lcFullPath) -Note "anr_tombstones=$anrAccessStatus; window_start_ts=$devLogcatStartTs"

    # --- STEP 2 (OPTIONAL): UI & CAMERA ---
    if ($RunUiAndCamera) {
        $curStep++
        $s2Start = Get-Date
        Write-Host ("[{0}/{1}] Running UI, Powerhub, Wallpaper & Camera checks..." -f $curStep, $totalSteps)
        $uiCamPath = Join-Path $RunDir "ui_camera.txt"

        # Check screen power and lockscreen BEFORE blind UI inputs (B5)
        $lockChkSh = @'
#!/system/bin/sh
# VERIFY ON DEVICE: dumpsys power & window lockscreen field names on target ROM
pwr=$(dumpsys power 2>&1)
win=$(dumpsys window 2>&1)
on_line=$(printf '%s\n' "$pwr" | grep -E 'Display Power: state=ON|mWakefulness=Awake' | head -n 1)
kg_line=$(printf '%s\n' "$win" | grep -E 'isKeyguardShowing=true|mShowingLockscreen=true|isStatusBarKeyguard=true|mInputRestricted=true' | head -n 1)
echo "SCREEN_ON=$([ -n "$on_line" ] && echo true || echo false)"
echo "KEYGUARD_LOCKED=$([ -n "$kg_line" ] && echo true || echo false)"
echo "RAW_LOCK_LINE=$kg_line"
'@
        $lockRes = Push-AndRunDeviceSh -AdbExe $adbExe -DeviceSerial $resolvedSerial -ScriptContent $lockChkSh -RemoteName "tulip_lockchk"
        if ($lockRes.Code -ne 0) {
            throw "Failed checking screen/lockscreen state (code=$($lockRes.Code)): $($lockRes.Text)"
        }
        $isScreenOn = $lockRes.Text -match 'SCREEN_ON=true'
        $isLocked = $lockRes.Text -match 'KEYGUARD_LOCKED=true'

        if (-not $isScreenOn -or $isLocked) {
            $skipReason = "Device screen off (screen_on=$isScreenOn) or keyguard active (locked=$isLocked)"
            Write-Utf8NoBom -Path $uiCamPath -Content ("UI_CAMERA_STATUS=SKIP`nREASON=$skipReason`n" + $lockRes.Text)
            $createdFilesAll.Add($uiCamPath)
            $metrics["powerhub_launch_ok"] = $null
            $metrics["wallpaper_total_time_ms"] = $null
            $metrics["camera_new_nonzero_files"] = $null
            Add-ManifestStep -Steps $stepsList -Name "ui_and_camera" -Code 0 -Status "SKIP" -StartedAt $s2Start -FinishedAt (Get-Date) -CreatedFiles @($uiCamPath) -Note $skipReason
        } else {
            # Lock screen awake during UI steps (restored in finally via initialSettings)
            $stayRes = Invoke-AdbShell -AdbExe $adbExe -DeviceSerial $resolvedSerial -Command "svc power stayon usb"
            if ($stayRes.Code -ne 0) { throw "Failed setting svc power stayon usb: $($stayRes.Text)" }

            $uiSh = @'
#!/system/bin/sh
set +e
echo "=== Powerhub Launch Check (VERIFY ON DEVICE) ==="
ph_out=$(am start -W 'com.android.settings/.Settings$PowerhubActivity' 2>&1)
ph_rc=$?
echo "POWERHUB_AM_RC=$ph_rc"
printf '%s\n' "$ph_out"
input keyevent 3 >/dev/null 2>&1
sleep 0.4

echo "=== Wallpaper Cold Check ==="
am force-stop com.android.wallpaper 2>&1
dumpsys gfxinfo com.android.wallpaper reset 2>&1
wp_out=$(am start -W com.android.wallpaper/com.android.customization.picker.CustomizationPickerActivity 2>&1)
wp_rc=$?
echo "WALLPAPER_AM_RC=$wp_rc"
printf '%s\n' "$wp_out"
sleep 1.0
dumpsys gfxinfo com.android.wallpaper 2>&1 | grep -E "Total frames|Janky frames|50th|90th"
input keyevent 3 >/dev/null 2>&1

echo "=== Camera Devices Info (VERIFY ON DEVICE) ==="
dumpsys media.camera 2>&1 | grep -E "Number of camera devices|Device [0-9]+ maps"

echo "=== Camera Photo and Video Safe Non-Destructive Check ==="
cam_dir="/sdcard/DCIM/Camera"
mkdir -p "$cam_dir" 2>&1
pre_list=$(ls -1A "$cam_dir" 2>&1 | sort)
echo "PRE_CAM_LIST_BEGIN"
printf '%s\n' "$pre_list"
echo "PRE_CAM_LIST_END"

am force-stop org.lineageos.aperture 2>&1
cam_p_out=$(am start -W org.lineageos.aperture/.CameraLauncher 2>&1)
echo "CAM_PHOTO_AM_RC=$?"
printf '%s\n' "$cam_p_out"
sleep 1.8
input keyevent 27 2>&1
sleep 1.6

cam_v_out=$(am start -W -a android.media.action.VIDEO_CAMERA 2>&1)
echo "CAM_VIDEO_AM_RC=$?"
printf '%s\n' "$cam_v_out"
sleep 2.0
input keyevent 27 2>&1
sleep 2.5
input keyevent 27 2>&1
sleep 1.2

post_list=$(ls -1A "$cam_dir" 2>&1 | sort)
new_nonzero=0
new_zero=0
echo "NEW_CAM_FILES_BEGIN"
for fn in $post_list; do
  if ! printf '%s\n' "$pre_list" | grep -Fxq -- "$fn"; then
    fp="${cam_dir}/${fn}"
    sz=$(wc -c < "$fp" 2>/dev/null || echo 0)
    echo "NEW_FILE|name=${fn}|bytes=${sz}"
    if [ "$sz" -gt 0 ] 2>/dev/null; then
      new_nonzero=$((new_nonzero + 1))
      rm -f -- "$fp" 2>&1
      echo "CLEANED_NEW_FILE|name=${fn}|rc=$?"
    else
      new_zero=$((new_zero + 1))
    fi
  fi
done
echo "NEW_CAM_FILES_END"
echo "CAM_NEW_NONZERO=${new_nonzero}|CAM_NEW_ZERO=${new_zero}"
am force-stop org.lineageos.aperture 2>&1
input keyevent 3 >/dev/null 2>&1
'@
            $uiRes = Push-AndRunDeviceSh -AdbExe $adbExe -DeviceSerial $resolvedSerial -ScriptContent $uiSh -RemoteName "tulip_ui_cam" -TimeoutMs 120000
            Write-Utf8NoBom -Path $uiCamPath -Content $uiRes.Text
            $createdFilesAll.Add($uiCamPath)

            # Parse Powerhub launch cleanly (C5)
            $phFailed = ($uiRes.Text -match 'POWERHUB_AM_RC=[1-9]') -or ($uiRes.Text -match 'Error:|Activity class .* does not exist|Unable to resolve Intent')
            $metrics["powerhub_launch_ok"] = if ($phFailed) { 0 } else { 1 }

            # Parse Wallpaper TotalTime cleanly (C6)
            $wpMatch = [regex]::Match($uiRes.Text, '=== Wallpaper Cold Check ===[\s\S]*?TotalTime:\s*(\d+)')
            $metrics["wallpaper_total_time_ms"] = if ($wpMatch.Success) { [int]$wpMatch.Groups[1].Value } else { $null }

            # Parse Camera new non-zero files (C7)
            $camMatch = [regex]::Match($uiRes.Text, 'CAM_NEW_NONZERO=(\d+)\|CAM_NEW_ZERO=(\d+)')
            $newNonZero = if ($camMatch.Success) { [int]$camMatch.Groups[1].Value } else { 0 }
            $newZero = if ($camMatch.Success) { [int]$camMatch.Groups[2].Value } else { 0 }
            $metrics["camera_new_nonzero_files"] = $newNonZero
            $uiStepStatus = if ($uiRes.Code -eq 0 -and -not $phFailed -and $newNonZero -gt 0 -and $newZero -eq 0) { "PASS" } else { "FAIL" }
            Add-ManifestStep -Steps $stepsList -Name "ui_and_camera" -Code $uiRes.Code -Status $uiStepStatus -StartedAt $s2Start -FinishedAt (Get-Date) -CreatedFiles @($uiCamPath) -Note "powerhub_ok=$($metrics['powerhub_launch_ok']); wallpaper_ms=$($metrics['wallpaper_total_time_ms']); new_nonzero=$newNonZero; new_zero=$newZero"
        }
    }

    # --- STEP 3 (OPTIONAL): THERMAL STRESS ---
    if ($RunThermalStress) {
        $curStep++
        $s3Start = Get-Date
        Write-Host ("[{0}/{1}] Running thermal pre-check cooldown and ${StressDurationSec}s stress..." -f $curStep, $totalSteps)
        $thermalCsvPath = Join-Path $RunDir "thermal_samples.csv"

        # Pre-stress cooldown gate against gates.json threshold (D2)
        $preTempGateCfg = $gatesConfig.pre_stress_max_temp_c
        $preTempThreshold = if ($null -ne $preTempGateCfg) { $preTempGateCfg.threshold } else { $null }

        $probeTempSh = @'
#!/system/bin/sh
for z in /sys/class/thermal/thermal_zone*; do
  [ -d "$z" ] || continue
  t=$(cat "${z}/type" 2>&1 | tr -d '\r\n')
  case "$t" in
    *cpu*|*tsens*|*quiet*|*skin*|battery)
      v=$(cat "${z}/temp" 2>&1 | tr -d '\r\n')
      echo "PROBE_TZ|zone=$(basename "$z")|type=${t}|raw=${v}"
      ;;
  esac
done
'@
        $cooldownPassed = $true
        $preTempMeasured = $null
        $coolStart = Get-Date
        while ($true) {
            $pRes = Push-AndRunDeviceSh -AdbExe $adbExe -DeviceSerial $resolvedSerial -ScriptContent $probeTempSh -RemoteName "tulip_probe_tz" -TimeoutMs 30000
            if ($pRes.Code -ne 0) { throw "Failed probing thermal zones: $($pRes.Text)" }
            $maxC = $null
            foreach ($pln in ($pRes.Text -split "`r?`n")) {
                $pm = [regex]::Match($pln, 'PROBE_TZ\|zone=[^|]+\|type=([^|]+)\|raw=([-0-9]+)')
                if ($pm.Success) {
                    $cVal = ConvertTo-Celsius -RawTemp $pm.Groups[2].Value
                    if ($null -ne $cVal -and ($null -eq $maxC -or $cVal -gt $maxC)) { $maxC = $cVal }
                }
            }
            $preTempMeasured = $maxC
            if ($null -eq $preTempThreshold -or "$preTempThreshold" -eq "") { break }
            if ($null -ne $maxC -and $maxC -le [double]$preTempThreshold) { break }
            if (((Get-Date) - $coolStart).TotalSeconds -ge $CooldownTimeoutSec) {
                $cooldownPassed = $false
                break
            }
            Start-Sleep -Seconds 5
        }
        $metrics["pre_stress_temp_c"] = $preTempMeasured

        if (-not $cooldownPassed) {
            Write-Utf8NoBom -Path $thermalCsvPath -Content "timestamp,zone,temp,cpu_freq,cooling_state`n"
            $createdFilesAll.Add($thermalCsvPath)
            Add-ManifestStep -Steps $stepsList -Name "thermal_stress" -Code 1 -Status "FAIL" -StartedAt $s3Start -FinishedAt (Get-Date) -CreatedFiles @($thermalCsvPath) -Note "Cooldown timeout after ${CooldownTimeoutSec}s; temp=${preTempMeasured}C > ${preTempThreshold}C"
        } else {
            # Discover thermal zones & policies and run sustained load with trap + watchdog timeout (B4, C3, D3, D4)
            $thSh = @"
#!/system/bin/sh
DURATION=$StressDurationSec
INTERVAL=$StressSampleIntervalSec
pids=""
cleanup() {
  for p in `$pids; do
    kill "`$p" 2>/dev/null
  done
  wait 2>/dev/null
  pids=""
}
trap cleanup EXIT INT TERM

cores=`$(grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo 8)
k=0
while [ "`$k" -lt "`$cores" ]; do
  sha256sum /dev/zero >/dev/null 2>&1 &
  pids="`$pids `$!"
  k=`$((k + 1))
done

# Self-watchdog timeout to prevent runaway load
(
  sleep `$((DURATION + 15))
  kill -TERM `$$ 2>/dev/null
) &
wdog=`$!
pids="`$pids `$wdog"

# Baseline policy cpuinfo_max_freq
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  [ -d "`$p" ] || continue
  pn=`$(basename "`$p")
  cim=`$(cat "`${p}/cpuinfo_max_freq" 2>&1 | tr -d '\r\n')
  echo "BASELINE_POLICY|`${pn}|cpuinfo_max=`${cim}"
done

echo "CSV_BEGIN"
echo "timestamp,zone,temp,cpu_freq,cooling_state"
elapsed=0
while [ "`$elapsed" -le "`$DURATION" ]; do
  ts=`$(date "+%Y-%m-%dT%H:%M:%S%z" 2>&1 | tr -d '\r\n')
  tz_str=""
  tz_primary_type="NOT_FOUND"
  tz_primary_temp="NA"
  for z in /sys/class/thermal/thermal_zone*; do
    [ -d "`$z" ] || continue
    zt=`$(cat "`${z}/type" 2>&1 | tr -d '\r\n')
    case "`$zt" in
      *cpu*|*tsens*|*quiet*|*skin*|battery)
        zv=`$(cat "`${z}/temp" 2>&1 | tr -d '\r\n')
        if [ "`$tz_primary_type" = "NOT_FOUND" ] || [ "`$zt" != "battery" ]; then
          tz_primary_type="`$zt"
          tz_primary_temp="`$zv"
        fi
        ;;
    esac
  done
  cpu_str=""
  for p in /sys/devices/system/cpu/cpufreq/policy*; do
    [ -d "`$p" ] || continue
    pn=`$(basename "`$p")
    cc=`$(cat "`${p}/scaling_cur_freq" 2>&1 | tr -d '\r\n')
    cm=`$(cat "`${p}/scaling_max_freq" 2>&1 | tr -d '\r\n')
    cpu_str="`${cpu_str}`${pn}:`${cc}/`${cm};"
  done
  [ -z "`$cpu_str" ] && cpu_str="NOT_FOUND"
  cdev_str=""
  for c in /sys/class/thermal/cooling_device*; do
    [ -d "`$c" ] || continue
    cn=`$(basename "`$c")
    ct=`$(cat "`${c}/type" 2>&1 | tr -d '\r\n')
    cs=`$(cat "`${c}/cur_state" 2>&1 | tr -d '\r\n')
    cdev_str="`${cdev_str}`${cn}(`${ct})=`${cs};"
  done
  [ -z "`$cdev_str" ] && cdev_str="NOT_FOUND"
  echo "`${ts},`${tz_primary_type},`${tz_primary_temp},`${cpu_str},`${cdev_str}"
  [ "`$elapsed" -ge "`$DURATION" ] && break
  sleep "`$INTERVAL"
  elapsed=`$((elapsed + INTERVAL))
done
echo "CSV_END"
cleanup
"@
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            $thRes = Push-AndRunDeviceSh -AdbExe $adbExe -DeviceSerial $resolvedSerial -ScriptContent $thSh -RemoteName "tulip_thermal" -TimeoutMs (($StressDurationSec + 60) * 1000)
            $sw.Stop()
            $actualSec = [Math]::Round($sw.Elapsed.TotalSeconds, 2)
            $metrics["thermal_actual_duration_sec"] = $actualSec

            # Extract CSV block and baseline policy max freqs
            $policyBaseMax = @{}
            $csvLines = New-Object 'System.Collections.Generic.List[string]'
            $inCsv = $false
            foreach ($tln in ($thRes.Text -split "`r?`n")) {
                $bm = [regex]::Match($tln, '^BASELINE_POLICY\|([^|]+)\|cpuinfo_max=(\d+)$')
                if ($bm.Success) { $policyBaseMax[$bm.Groups[1].Value] = [double]$bm.Groups[2].Value }
                elseif ($tln -eq "CSV_BEGIN") { $inCsv = $true; continue }
                elseif ($tln -eq "CSV_END") { $inCsv = $false; continue }
                elseif ($inCsv) { $csvLines.Add($tln) }
            }
            Write-Utf8NoBom -Path $thermalCsvPath -Content (($csvLines -join "`n") + "`n")
            $createdFilesAll.Add($thermalCsvPath)

            # Parse peak temp and throttled % (D3)
            $peakTemp = $null
            $sampleCount = 0
            $throttledCount = 0
            for ($si = 1; $si -lt $csvLines.Count; $si++) {
                $cols = $csvLines[$si] -split ','
                if ($cols.Count -lt 5) { continue }
                $sampleCount++
                $tc = ConvertTo-Celsius -RawTemp $cols[2]
                if ($null -ne $tc -and ($null -eq $peakTemp -or $tc -gt $peakTemp)) { $peakTemp = $tc }
                $sampleThrottled = $false
                foreach ($pmPart in ($cols[3] -split ';')) {
                    $pm2 = [regex]::Match($pmPart, '^([^:]+):(\d+)/(\d+)$')
                    if ($pm2.Success) {
                        $polName = $pm2.Groups[1].Value
                        $curMax = [double]$pm2.Groups[3].Value
                        if ($policyBaseMax.ContainsKey($polName) -and $curMax -lt $policyBaseMax[$polName]) {
                            $sampleThrottled = $true
                        }
                    }
                }
                if ($sampleThrottled) { $throttledCount++ }
            }
            $metrics["thermal_peak_temp_c"] = $peakTemp
            $metrics["cpu_throttled_pct"] = if ($sampleCount -gt 0) { [Math]::Round(($throttledCount * 100.0) / $sampleCount, 2) } else { $null }

            $thStatus = if ($thRes.Code -eq 0 -and $sampleCount -gt 0) { "PASS" } else { "FAIL" }
            Add-ManifestStep -Steps $stepsList -Name "thermal_stress" -Code $thRes.Code -Status $thStatus -StartedAt $s3Start -FinishedAt (Get-Date) -CreatedFiles @($thermalCsvPath) -Note "target=${StressDurationSec}s; actual=${actualSec}s; samples=$sampleCount; peak=${peakTemp}C; throttled=$($metrics['cpu_throttled_pct'])%"
        }
    }

    # --- FINAL STEP: Windowed Logcat, Gate Evaluation & Reports ---
    $curStep++
    $s4Start = Get-Date
    Write-Host ("[{0}/{1}] Capturing windowed logcat and evaluating gates..." -f $curStep, $totalSteps)

    # Windowed logcat using start timestamp (A4; VERIFY ON DEVICE logcat -T format)
    $lcWinArgs = if (-not [string]::IsNullOrWhiteSpace($devLogcatStartTs)) {
        @("logcat", "-b", "all", "-v", "threadtime", "-T", $devLogcatStartTs, "-d")
    } else {
        @("logcat", "-b", "all", "-v", "threadtime", "-d")
    }
    $lcWinRes = Invoke-AdbRaw -AdbExe $adbExe -DeviceSerial $resolvedSerial -Args $lcWinArgs -TimeoutMs 60000
    if ($lcWinRes.Code -ne 0) {
        throw "Failed capturing logcat_window (code=$($lcWinRes.Code)): $($lcWinRes.Text)"
    }
    $lcWinPath = Join-Path $RunDir "logcat_window.txt"
    Write-Utf8NoBom -Path $lcWinPath -Content $lcWinRes.Text
    $createdFilesAll.Add($lcWinPath)

    $winLines = @($lcWinRes.Text -split "`r?`n")
    $lcStats = Parse-LogcatLines -Lines $winLines -CriticalPackages $criticalPackages

    $metrics["fatal_all_count"] = $lcStats.fatal_all_count
    $metrics["fatal_critical_count"] = $lcStats.fatal_critical_count
    $metrics["avc_denied_count"] = $lcStats.avc_denied_count
    $metrics["libperfmgr_err_count"] = $lcStats.libperfmgr_err_count
    $metrics["system_service_reg_err_count"] = $lcStats.system_service_reg_err_count
    $metrics["appop_service_err_count"] = $lcStats.appop_service_err_count

    # Evaluate pre_stress_max_temp_c gate if Thermal ran
    if ($RunThermalStress) {
        $preTh = if ($baselineMap.ContainsKey("pre_stress_temp_c")) { $baselineMap["pre_stress_temp_c"] } elseif ($null -ne $gatesConfig.pre_stress_max_temp_c) { $gatesConfig.pre_stress_max_temp_c.threshold } else { $null }
        $gatesResults.Add((Evaluate-Gate -Name "pre_stress_max_temp_c" -Metric "pre_stress_temp_c" -Value $metrics["pre_stress_temp_c"] -Threshold $preTh -Operator "<=" -Unit "C" -Required $true -Comment "Starting temperature before thermal stress"))
    }

    foreach ($gCfg in @($gatesConfig.gates)) {
        $mKey = "$($gCfg.metric)"
        $val = if ($metrics.Contains($mKey)) { $metrics[$mKey] } else { $null }
        $thr = if ($baselineMap.ContainsKey($mKey)) { $baselineMap[$mKey] } else { $gCfg.threshold }
        $isReq = [bool]$gCfg.required
        $forced = ""
        $note = "$($gCfg.comment)"

        if ($gCfg.name -eq "avc_denied" -and $StrictAvc) {
            $isReq = $true
            if ($null -eq $thr) { $thr = 0 }
        }
        if ($gCfg.name -eq "fatal_critical_packages" -and $criticalPackages.Count -eq 0) {
            $forced = "UNKNOWN"
            $note = "critical_packages list is empty in gates.json (VERIFY ON DEVICE)"
        }
        if (-not $RunUiAndCamera -and $gCfg.name -in @("powerhub_launch", "wallpaper_cold_total_ms", "camera_media_capture")) {
            $forced = "SKIP"
            $note = "-RunUiAndCamera not specified"
        }
        if (-not $RunThermalStress -and $gCfg.name -in @("thermal_max_temp_c", "cpu_throttled_time_pct")) {
            $forced = "SKIP"
            $note = "-RunThermalStress not specified"
        }
        if ($RunUiAndCamera -and $gCfg.name -in @("powerhub_launch", "wallpaper_cold_total_ms", "camera_media_capture")) {
            $uiStep = $stepsList | Where-Object { $_.name -eq "ui_and_camera" } | Select-Object -First 1
            if ($uiStep -and $uiStep.status -eq "SKIP") {
                $forced = "SKIP"
                $note = $uiStep.note
            }
        }

        $gatesResults.Add((Evaluate-Gate -Name $gCfg.name -Metric $mKey -Value $val -Threshold $thr -Operator $gCfg.operator -Unit $gCfg.unit -Required $isReq -ForcedStatus $forced -Comment $note))
    }

    # Add explicit INFO gate for ANR/tombstone access level (C2)
    $gatesResults.Add((Evaluate-Gate -Name "anr_tombstones_visibility" -Metric "anr_tombstones_access" -Value $anrAccessStatus -Threshold $null -Operator "==" -Unit "state" -Required $false -ForcedStatus $anrAccessStatus -Comment "LIMITED means root is required to inspect /data/anr and /data/tombstones"))

    Add-ManifestStep -Steps $stepsList -Name "window_logcat_and_gates" -Code 0 -Status "PASS" -StartedAt $s4Start -FinishedAt (Get-Date) -CreatedFiles @($lcWinPath) -Note "evaluated_gates=$($gatesResults.Count)"
} catch {
    $fatalInfraError = $_.Exception.Message
    Write-Host "[ERROR] Infrastructure/Device failure: $fatalInfraError"
    Add-ManifestStep -Steps $stepsList -Name "fatal_error" -Code 3 -Status "FAIL" -StartedAt (Get-Date) -FinishedAt (Get-Date) -Note $fatalInfraError
} finally {
    # Always attempt cleanup of stress load processes and restore settings on device (B2, B4, E7)
    if ($adbExe -and $resolvedSerial) {
        try {
            # Host fallback cleanup for orphaned sha256sum stress processes (VERIFY ON DEVICE)
            $killCmd = "pkill -f 'sha256sum /dev/zero' 2>/dev/null || for p in /proc/[0-9]*; do pid=`$(basename ""`$p""); cl=`$(tr '\0' ' ' < ""`$p/cmdline"" 2>/dev/null); case ""`$cl"" in *'sha256sum /dev/zero'*) kill -TERM `"`$pid`" 2>/dev/null ;; esac; done"
            [void](Invoke-AdbShell -AdbExe $adbExe -DeviceSerial $resolvedSerial -Command $killCmd -TimeoutMs 15000)
        } catch {}

        if ($null -ne $initialSettings) {
            try {
                [void](Invoke-AdbShell -AdbExe $adbExe -DeviceSerial $resolvedSerial -Command "svc power stayon false")
                $origStay = $initialSettings.stay_on_while_plugged_in
                if ([string]::IsNullOrWhiteSpace($origStay) -or $origStay -eq "null") {
                    $putRes = Invoke-AdbShell -AdbExe $adbExe -DeviceSerial $resolvedSerial -Command "settings delete global stay_on_while_plugged_in"
                } else {
                    $putRes = Invoke-AdbShell -AdbExe $adbExe -DeviceSerial $resolvedSerial -Command "settings put global stay_on_while_plugged_in $origStay"
                }
                $chkRes = Invoke-AdbShell -AdbExe $adbExe -DeviceSerial $resolvedSerial -Command "settings get global stay_on_while_plugged_in"
                $actualStay = $chkRes.Text.Trim()
                $restoredOk = ($putRes.Code -eq 0) -and ($chkRes.Code -eq 0) -and ($actualStay -eq $origStay)
                $restoreVerification = [ordered]@{
                    verified = $restoredOk
                    checks   = @(
                        [ordered]@{
                            setting  = "global.stay_on_while_plugged_in"
                            expected = $origStay
                            actual   = $actualStay
                            verified = $restoredOk
                        }
                    )
                }
            } catch {
                $restoreVerification = [ordered]@{
                    verified = $false
                    error    = $_.Exception.Message
                }
            }
        }
    }

    # Determine strict exit code (A3)
    $finalCode = 0
    if ($null -ne $fatalInfraError) {
        $finalCode = 3
    } else {
        $hasRequiredFail = @($gatesResults | Where-Object { $_.status -eq "FAIL" }).Count -gt 0
        $hasRequiredUnknown = @($gatesResults | Where-Object { $_.required -and $_.status -eq "UNKNOWN" }).Count -gt 0
        $restoreFailed = ($null -ne $restoreVerification) -and (-not $restoreVerification.verified)
        if ($hasRequiredFail -or $restoreFailed) {
            $finalCode = 1
        } elseif ($Strict -and $hasRequiredUnknown) {
            $finalCode = 2
        } else {
            $finalCode = 0
        }
    }

    if (Test-Path -LiteralPath $RunDir) {
        $summaryObj = [ordered]@{
            run_id               = $runId
            serial               = $resolvedSerial
            fingerprint          = $firmwareInfo["fingerprint"]
            script_version       = $ScriptVersion
            firmware             = $firmwareInfo
            fatal_details        = if ($null -ne $metrics["fatal_all_count"] -and (Get-Variable -Name lcStats -ErrorAction SilentlyContinue)) { @($lcStats.fatal_details) } else { @() }
            libperfmgr_samples   = if (Get-Variable -Name lcStats -ErrorAction SilentlyContinue) { @($lcStats.libperfmgr_samples) } else { @() }
            restore_verification = $restoreVerification
            overall_exit_code    = $finalCode
            gates                = @($gatesResults.ToArray())
        }
        $sumJsonPath = Join-Path $RunDir "SUMMARY.json"
        Write-Utf8NoBom -Path $sumJsonPath -Content ($summaryObj | ConvertTo-Json -Depth 8)

        $txtLines = New-Object 'System.Collections.Generic.List[string]'
        $txtLines.Add("=== TULIP REGRESSION SUMMARY ($runId) ===")
        $txtLines.Add("Serial: $resolvedSerial | ScriptVersion: $ScriptVersion | ExitCode: $finalCode")
        foreach ($fk in $firmwareInfo.Keys) { $txtLines.Add("${fk}: $($firmwareInfo[$fk])") }
        $txtLines.Add("")
        $txtLines.Add("=== GATES ===")
        foreach ($gr in $gatesResults) {
            $thrShow = if ($null -eq $gr.threshold) { "UNSET" } else { "$($gr.operator) $($gr.threshold)" }
            $txtLines.Add(("[{0}] {1} | value={2} {3} | threshold={4} | req={5} | {6}" -f $gr.status, $gr.name, $gr.value, $gr.unit, $thrShow, $gr.required, $gr.comment))
        }
        if ($null -ne $restoreVerification) {
            $txtLines.Add("")
            $txtLines.Add("RestoreVerified: $($restoreVerification.verified)")
        }
        $sumTxtPath = Join-Path $RunDir "SUMMARY.txt"
        Write-Utf8NoBom -Path $sumTxtPath -Content (($txtLines -join "`n") + "`n")
        Write-Host (($txtLines -join "`n"))

        $manifest.steps = @($stepsList.ToArray())
        $manifest.restore_verification = $restoreVerification
        $manifest.overall_exit_code = $finalCode
        $manifest.error = $fatalInfraError
        $manifest.finished_at_utc = (Get-Date).ToUniversalTime().ToString("o")
        $manPath = Join-Path $RunDir "session_manifest.json"
        Write-Utf8NoBom -Path $manPath -Content ($manifest | ConvertTo-Json -Depth 8)
    }
}

exit $finalCode
