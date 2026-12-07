# Restore module: captures all pre-session settings (including stay_on_while_plugged_in)
# and in finally restores them, re-reads each key from device, and logs verification to manifest.

function Get-TrackedSettingKeys {
    return @(
        @{ ns = "global"; key = "window_animation_scale" },
        @{ ns = "global"; key = "transition_animation_scale" },
        @{ ns = "global"; key = "animator_duration_scale" },
        @{ ns = "global"; key = "disable_window_blurs" },
        @{ ns = "global"; key = "stay_on_while_plugged_in" },
        @{ ns = "system"; key = "screen_brightness_mode" },
        @{ ns = "system"; key = "screen_brightness" },
        @{ ns = "global"; key = "airplane_mode_on" },
        @{ ns = "global"; key = "zen_mode" }
    )
}

function Save-InitialDeviceSettings {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$OutJsonPath
    )
    $keys = Get-TrackedSettingKeys
    $saved = [ordered]@{}
    foreach ($item in $keys) {
        $ns = $item.ns; $k = $item.key
        $r = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "settings get $ns $k"
        $val = $r.StdOut.Trim()
        if ($r.ExitCode -ne 0) {
            throw "Failed reading initial setting $ns/$k : rc=$($r.ExitCode) $($r.StdOut)"
        }
        $saved["${ns}.${k}"] = [pscustomobject]@{
            namespace = $ns
            key       = $k
            value     = $val
        }
    }
    $pwrStay = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "dumpsys power | grep -E 'mStayOnWhilePluggedIn|StayOn'"
    $saved["_power_stayon_snapshot"] = $pwrStay.StdOut.Trim()

    [System.IO.File]::WriteAllText($OutJsonPath, ($saved | ConvertTo-Json -Depth 4), (New-Object System.Text.UTF8Encoding $false))
    return $saved
}

function Restore-AndVerifyDeviceSettings {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)]$InitialSettings,
        [bool]$KeepTempOnFailure = $false
    )
    $keys = Get-TrackedSettingKeys
    $checks = @()
    $allOk = $true

    # Reset svc power stayon explicitly before applying stay_on_while_plugged_in
    [void](Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "svc power stayon false")

    foreach ($item in $keys) {
        $ns = $item.ns; $k = $item.key; $fullKey = "${ns}.${k}"
        $entry = $InitialSettings[$fullKey]
        $origVal = if ($null -ne $entry) { "$($entry.value)" } else { "null" }

        if ([string]::IsNullOrWhiteSpace($origVal) -or $origVal -eq "null") {
            $putRes = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "settings delete $ns $k"
        } else {
            $putRes = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "settings put $ns $k $origVal"
        }

        $readBack = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "settings get $ns $k"
        $actualVal = $readBack.StdOut.Trim()
        $verified = ($putRes.ExitCode -eq 0) -and ($readBack.ExitCode -eq 0) -and ($actualVal -eq $origVal)
        if (-not $verified) { $allOk = $false }

        $checks += [pscustomobject]@{
            setting  = $fullKey
            expected = $origVal
            actual   = $actualVal
            verified = $verified
        }
    }

    # Stop any leftover background logger and return to Home
    [void](Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "/data/local/tmp/tulip_bench/device_temp_logger.sh stop >/dev/null 2>&1; input keyevent 3 >/dev/null 2>&1")
    if (-not $KeepTempOnFailure) {
        [void](Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "rm -rf /data/local/tmp/tulip_bench")
    }

    return [pscustomobject]@{
        overall_verified = $allOk
        restored_at_utc  = (Get-Date).ToUniversalTime().ToString("o")
        checks           = $checks
    }
}

Export-ModuleMember -Function Save-InitialDeviceSettings, Restore-AndVerifyDeviceSettings
