# Validation & schema enforcement module.
# Requirement 7: Any empty, malformed, or failed am/dumpsys/sysfs output MUST become status="FAIL", never silent empty/zero.

function New-MeasurementRecord {
    param(
        [string]$FirmwareId,
        [string]$Fingerprint,
        [string]$RunId,
        [string]$Scenario,
        [string]$Mode,
        [int]$Iteration,
        [string]$Metric,
        $Value,
        [string]$Unit,
        [string]$Timestamp,
        $TempC,
        $BatteryLevel,
        [string]$Charging,
        [string]$NavMode,
        [ValidateSet("PASS", "FAIL", "WARMUP", "NOT_MEASURED")][string]$Status
    )
    return [pscustomobject]@{
        firmware_id   = $FirmwareId
        fingerprint   = $Fingerprint
        run_id        = $RunId
        scenario      = $Scenario
        mode          = $Mode
        iteration     = $Iteration
        metric        = $Metric
        value         = if ($null -eq $Value -or "$Value" -eq "") { "NA" } else { "$Value" }
        unit          = $Unit
        timestamp     = $Timestamp
        temp          = if ($null -eq $TempC -or "$TempC" -eq "") { "NA" } else { "$TempC" }
        battery_level = if ($null -eq $BatteryLevel -or "$BatteryLevel" -eq "") { "NA" } else { "$BatteryLevel" }
        charging      = $Charging
        nav_mode      = $NavMode
        status        = $Status
    }
}

function Parse-AmStartFile {
    param([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path $Path)) {
        return [pscustomobject]@{ Valid = $false; Reason = "Missing file: $Path" }
    }
    $raw = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
    if ([string]::IsNullOrWhiteSpace($raw)) {
        return [pscustomobject]@{ Valid = $false; Reason = "Empty am start output" }
    }
    $statusLine = ($raw -split "`r?`n" | Where-Object { $_ -match '^Status:\s*(.+)$' } | Select-Object -First 1)
    if (-not $statusLine -or $statusLine -notmatch 'Status:\s*ok') {
        return [pscustomobject]@{ Valid = $false; Reason = "am start non-ok status: $statusLine" }
    }
    $launchState = "NA"
    if ($raw -match 'LaunchState:\s*(\S+)') { $launchState = $Matches[1] }
    $totalTime = $null
    if ($raw -match 'TotalTime:\s*(\d+)') { $totalTime = [double]$Matches[1] }
    $waitTime = $null
    if ($raw -match 'WaitTime:\s*(\d+)') { $waitTime = [double]$Matches[1] }

    if ($null -eq $totalTime) {
        return [pscustomobject]@{ Valid = $false; Reason = "TotalTime missing in am start output" }
    }
    return [pscustomobject]@{
        Valid       = $true
        LaunchState = $launchState
        TotalTimeMs = $totalTime
        WaitTimeMs  = if ($null -ne $waitTime) { $waitTime } else { [double]::NaN }
        Reason      = ""
    }
}

function Parse-GfxInfoFile {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [bool]$RequireNonZeroFrames = $true
    )
    if (-not (Test-Path $Path)) {
        return [pscustomobject]@{ Valid = $false; Reason = "Missing file: $Path" }
    }
    $raw = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
    if ([string]::IsNullOrWhiteSpace($raw)) {
        return [pscustomobject]@{ Valid = $false; Reason = "Empty dumpsys gfxinfo output" }
    }

    $totalFrames = $null
    $jankyFrames = $null
    $jankPct = $null
    $p50 = $null; $p90 = $null; $p95 = $null; $p99 = $null
    $missedVsync = $null; $slowUi = $null

    if ($raw -match 'Total frames rendered:\s*(\d+)') { $totalFrames = [int]$Matches[1] }
    if ($raw -match 'Janky frames:\s*(\d+)\s*\(([\d.]+)%\)') {
        $jankyFrames = [int]$Matches[1]
        $jankPct = [double]$Matches[2]
    }
    if ($raw -match '50th percentile:\s*(\d+)ms') { $p50 = [double]$Matches[1] }
    if ($raw -match '90th percentile:\s*(\d+)ms') { $p90 = [double]$Matches[1] }
    if ($raw -match '95th percentile:\s*(\d+)ms') { $p95 = [double]$Matches[1] }
    if ($raw -match '99th percentile:\s*(\d+)ms') { $p99 = [double]$Matches[1] }
    if ($raw -match 'Number Missed Vsync:\s*(\d+)') { $missedVsync = [int]$Matches[1] }
    if ($raw -match 'Number Slow UI thread:\s*(\d+)') { $slowUi = [int]$Matches[1] }

    if ($null -eq $totalFrames -or $null -eq $jankPct) {
        return [pscustomobject]@{ Valid = $false; Reason = "Required gfxinfo frame summary lines missing" }
    }
    if ($RequireNonZeroFrames -and $totalFrames -le 0) {
        return [pscustomobject]@{ Valid = $false; Reason = "Total frames rendered == 0 (invalid capture or app did not render)" }
    }

    return [pscustomobject]@{
        Valid       = $true
        TotalFrames = $totalFrames
        JankyFrames = $jankyFrames
        JankPct     = $jankPct
        P50Ms       = $p50
        P90Ms       = $p90
        P95Ms       = $p95
        P99Ms       = $p99
        MissedVsync = $missedVsync
        SlowUi      = $slowUi
        Reason      = ""
    }
}

function Parse-MemInfoFile {
    param([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path $Path)) {
        return [pscustomobject]@{ Valid = $false; Reason = "Missing file: $Path" }
    }
    $raw = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
    if ([string]::IsNullOrWhiteSpace($raw)) {
        return [pscustomobject]@{ Valid = $false; Reason = "Empty dumpsys meminfo output" }
    }
    $totalPssKb = $null
    if ($raw -match 'TOTAL PSS:\s*(\d+)' -or $raw -match 'TOTAL:\s*(\d+)') {
        $totalPssKb = [double]$Matches[1]
    }
    if ($null -eq $totalPssKb) {
        return [pscustomobject]@{ Valid = $false; Reason = "TOTAL PSS line missing in dumpsys meminfo" }
    }
    return [pscustomobject]@{ Valid = $true; TotalPssKb = $totalPssKb; Reason = "" }
}

function Export-Measurements {
    param(
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][System.Collections.Generic.List[object]]$Records,
        [Parameter(Mandatory = $true)][string]$CsvPath,
        [Parameter(Mandatory = $true)][string]$JsonPath
    )
    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    $csvText = ($Records | ConvertTo-Csv -NoTypeInformation) -join "`n"
    [System.IO.File]::WriteAllText($CsvPath, $csvText + "`n", $utf8NoBom)
    $jsonText = $Records | ConvertTo-Json -Depth 4
    if ($Records.Count -eq 1) { $jsonText = "[" + $jsonText + "]" }
    elseif ($Records.Count -eq 0) { $jsonText = "[]" }
    [System.IO.File]::WriteAllText($JsonPath, $jsonText, $utf8NoBom)
}

Export-ModuleMember -Function New-MeasurementRecord, Parse-AmStartFile, Parse-GfxInfoFile, Parse-MemInfoFile, Export-Measurements
