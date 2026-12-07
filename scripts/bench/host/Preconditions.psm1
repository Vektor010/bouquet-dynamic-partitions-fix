# Preconditions module: validates real device state before any measurement begins.
# Rejects hidden overrides (e.g. non-1.0 animation scales, disable_window_blurs) unless explicitly marked as experimental.

function Test-SessionPreconditions {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$OutFile,
        [int]$MinBatteryPct = 30,
        [int]$MaxBatteryPct = 98,
        [double]$MaxStartTempC = 38.0,
        [bool]$AllowCharging = $false,
        [bool]$AllowNonStockExperiment = $false,
        [int]$DexoptWaitSec = 120,
        [string[]]$TargetPackages = @("com.android.settings", "com.android.systemui")
    )

    $pkgCsv = ($TargetPackages -join ",")
    $argAllowChg = if ($AllowCharging) { "true" } else { "false" }
    $argAllowExp = if ($AllowNonStockExperiment) { "true" } else { "false" }

    $cmd = "/data/local/tmp/tulip_bench/device_preconditions.sh $MinBatteryPct $MaxBatteryPct $MaxStartTempC $argAllowChg $argAllowExp $DexoptWaitSec '$pkgCsv'"
    $res = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command $cmd -TimeoutMs (($DexoptWaitSec + 60) * 1000)

    [System.IO.File]::WriteAllText($OutFile, $res.StdOut, (New-Object System.Text.UTF8Encoding $false))

    $gates = @()
    foreach ($line in ($res.StdOut -split "`r?`n")) {
        if ($line -match '^PRECONDITION\|status=([^|]+)\|gate=([^|]+)\|detail=(.*)$') {
            $gates += [pscustomobject]@{
                gate   = $Matches[2]
                status = $Matches[1]
                detail = $Matches[3]
            }
        }
    }

    $fails = @($gates | Where-Object { $_.status -eq "FAIL" })
    $warns = @($gates | Where-Object { $_.status -eq "WARN" })
    $passed = ($res.ExitCode -eq 0) -and ($fails.Count -eq 0) -and ($gates.Count -gt 0)

    return [pscustomobject]@{
        Passed       = $passed
        ExitCode     = $res.ExitCode
        Gates        = $gates
        FailCount    = $fails.Count
        WarnCount    = $warns.Count
        OutputFile   = $OutFile
    }
}

Export-ModuleMember -Function Test-SessionPreconditions
