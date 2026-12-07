# Environment snapshot module: collects ROM fingerprint, kernel, navigation_mode, dynamic sysfs inventory, and app dexopt states.

function Get-SessionEnvSnapshot {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$OutTxtPath,
        [Parameter(Mandatory = $true)][string]$OutJsonPath,
        [string[]]$TargetPackages = @("com.android.settings", "com.android.systemui")
    )

    $pkgCsv = ($TargetPackages -join ",")
    $cmd = "/data/local/tmp/tulip_bench/device_env_snapshot.sh '$pkgCsv'"
    $res = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command $cmd -TimeoutMs 60000
    [System.IO.File]::WriteAllText($OutTxtPath, $res.StdOut, (New-Object System.Text.UTF8Encoding $false))

    if ($res.ExitCode -ne 0 -or [string]::IsNullOrWhiteSpace($res.StdOut)) {
        throw "EnvSnapshot collection failed: rc=$($res.ExitCode) err=$($res.StdErr)"
    }

    $props = @{}
    $cpuPolicies = @()
    $thermalZones = @()
    $coolingDevices = @()
    $packages = @()
    $refThermal = @{}
    $gpuFreqPath = "MISSING"

    foreach ($line in ($res.StdOut -split "`r?`n")) {
        if ($line -match '^CPU_POLICY\|(.+)$') {
            $kv = @{}
            foreach ($part in ($Matches[1] -split '\|')) { if ($part -match '^([^=]+)=(.*)$') { $kv[$Matches[1]] = $Matches[2] } }
            $cpuPolicies += [pscustomobject]$kv
        } elseif ($line -match '^THERMAL_ZONE\|(.+)$') {
            $kv = @{}
            foreach ($part in ($Matches[1] -split '\|')) { if ($part -match '^([^=]+)=(.*)$') { $kv[$Matches[1]] = $Matches[2] } }
            $thermalZones += [pscustomobject]$kv
        } elseif ($line -match '^REF_ZONE_PATH=([^|]+)\|REF_ZONE_TYPE=(.+)$') {
            $refThermal = @{ path = $Matches[1]; type = $Matches[2] }
        } elseif ($line -match '^COOLING_DEV\|(.+)$') {
            $kv = @{}
            foreach ($part in ($Matches[1] -split '\|')) { if ($part -match '^([^=]+)=(.*)$') { $kv[$Matches[1]] = $Matches[2] } }
            $coolingDevices += [pscustomobject]$kv
        } elseif ($line -match '^GPU_FREQ_PATH=(.+)$') {
            $gpuFreqPath = $Matches[1]
        } elseif ($line -match '^PKG\|(.+)$') {
            $kv = @{}
            foreach ($part in ($Matches[1] -split '\|')) { if ($part -match '^([^=]+)=(.*)$') { $kv[$Matches[1]] = $Matches[2] } }
            $packages += [pscustomobject]$kv
        } elseif ($line -match '^NAV_MODE=([^|]+)\|NAV_SETTING=([^|]+)\|NAV_OVERLAY=(.*)$') {
            $props["navigation_mode"] = $Matches[1]
            $props["navigation_setting"] = $Matches[2]
            $props["navigation_overlay"] = $Matches[3]
        } elseif ($line -match '^([A-Za-z0-9_.]+)=(.*)$') {
            $props[$Matches[1]] = $Matches[2]
        }
    }

    $snap = [pscustomobject]@{
        captured_at_utc  = (Get-Date).ToUniversalTime().ToString("o")
        exit_code        = $res.ExitCode
        identity         = $props
        ref_thermal_zone = $refThermal
        gpu_freq_path    = $gpuFreqPath
        cpu_policies     = $cpuPolicies
        thermal_zones    = $thermalZones
        cooling_devices  = $coolingDevices
        packages         = $packages
    }

    $json = $snap | ConvertTo-Json -Depth 6
    [System.IO.File]::WriteAllText($OutJsonPath, $json, (New-Object System.Text.UTF8Encoding $false))
    return $snap
}

Export-ModuleMember -Function Get-SessionEnvSnapshot
