#Requires -Version 5.1
<#
.SYNOPSIS
    Redmi Note 6 Pro (Tulip) - Android 17 Optimization Engine (NexCore Standard).
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet("0", "0.5", "1.0")]
    [string]$AnimationScale = "0",
    [switch]$SkipDexopt,
    [switch]$SkipReboot,
    [switch]$DebugMode
)

$ErrorActionPreference = "Stop"
$script:Sw = [System.Diagnostics.Stopwatch]::StartNew()
$script:EnableDebug = $DebugMode -or ($env:NEXCORE_DEBUG -eq "1")
$script:SessionTempDir = $null
$script:AdbExe = $null

function Write-NexCoreLog {
    param(
        [Parameter(Mandatory = $true)][ValidateSet("INFO", "SUCCESS", "WARN", "ERROR", "DEBUG")][string]$Level,
        [Parameter(Mandatory = $true)][string]$Message
    )
    if ($Level -eq "DEBUG" -and -not $script:EnableDebug) { return }
    $color = switch ($Level) {
        "SUCCESS" { "Green" }
        "WARN"    { "Yellow" }
        "ERROR"   { "Red" }
        "DEBUG"   { "DarkGray" }
        default   { "Gray" }
    }
    Write-Host ("[{0,-7}] {1}" -f $Level, $Message) -ForegroundColor $color
}

function Resolve-AdbExecutable {
    $cmd = Get-Command "adb" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $repoRoot = Split-Path $PSScriptRoot -Parent
    $parentRoot = Split-Path $repoRoot -Parent
    foreach ($candidate in @(
        (Join-Path $repoRoot "adb\adb.exe"),
        (Join-Path $parentRoot "adb\adb.exe")
    )) {
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
    }
    return $null
}

function Clear-NexCoreSessionTemp {
    if ([string]::IsNullOrWhiteSpace($script:SessionTempDir)) { return }
    $tempRoot = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath())
    $candidate = [System.IO.Path]::GetFullPath($script:SessionTempDir)
    if (-not $candidate.StartsWith($tempRoot, [System.StringComparison]::OrdinalIgnoreCase)) { return }
    if ((Split-Path -Leaf $candidate) -notlike "NexCore_TulipOpt_*") { return }
    if (Test-Path -LiteralPath $candidate) {
        try {
            Remove-Item -LiteralPath $candidate -Recurse -Force -ErrorAction Stop
            Write-NexCoreLog -Level "DEBUG" -Message "Cleaned session temp: $candidate"
        } catch {
            Write-NexCoreLog -Level "WARN" -Message "Could not remove temp directory '$candidate': $($_.Exception.Message)"
        }
    }
}

function Invoke-AdbShell {
    param([string]$Cmd)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $output = & $script:AdbExe shell $Cmd 2>&1
        return ($output | Out-String).Trim()
    } finally {
        $ErrorActionPreference = $prev
    }
}

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "  NexCore | Tulip Android 17 Optimization Engine v1.3" -ForegroundColor Cyan
Write-Host "======================================================================" -ForegroundColor Cyan

try {
    $script:AdbExe = Resolve-AdbExecutable
    if (-not $script:AdbExe) {
        Write-NexCoreLog -Level "ERROR" -Message "adb.exe not found in PATH or local adb/ folder."
        exit 1
    }

    Write-NexCoreLog -Level "INFO" -Message "[1/6] Pre-flight connectivity & hardware checks..."
    $devLines = & $script:AdbExe devices 2>$null
    $devPattern = if ([string]::IsNullOrWhiteSpace($env:ANDROID_SERIAL)) { "device$" } else { "^" + [regex]::Escape($env:ANDROID_SERIAL) + "\s+device$" }
    $devices = $devLines | Select-String $devPattern
    if (-not $devices) {
        Write-NexCoreLog -Level "ERROR" -Message "No authorized ADB device detected!"
        exit 1
    }

    $deviceModel = Invoke-AdbShell "getprop ro.product.device"
    $buildVersion = Invoke-AdbShell "getprop ro.build.version.release"
    $sdkVersion = Invoke-AdbShell "getprop ro.build.version.sdk"
    Write-NexCoreLog -Level "INFO" -Message "Detected Device: $deviceModel (Android $buildVersion, SDK $sdkVersion)"

    $supportedCodenames = @("tulip", "twolip", "bouquet")
    if ($supportedCodenames -notcontains $deviceModel.ToLower().Trim()) {
        Write-NexCoreLog -Level "ERROR" -Message "Unsupported codename '$deviceModel'. Aborting to prevent device damage."
        exit 1
    }

    $sdkInt = 0
    [void][int]::TryParse($sdkVersion, [ref]$sdkInt)
    if ($sdkInt -lt 34) {
        Write-NexCoreLog -Level "ERROR" -Message "Unsupported Android SDK '$sdkVersion' (requires SDK 34+)."
        exit 1
    }

    $idStr = Invoke-AdbShell "id"
    if ($idStr -notmatch "uid=0\(root\)") {
        Write-NexCoreLog -Level "ERROR" -Message "ADB root not available ($idStr). Enable ADB Root in BakaSU / KernelSU."
        exit 1
    }
    Write-NexCoreLog -Level "SUCCESS" -Message "Verified Tulip root target: $idStr"

    # [2/6] Single-pass package query
    Write-NexCoreLog -Level "INFO" -Message "[2/6] Disabling redundant packages for user 0..."
    $packagesToDebloat = @(
        "com.android.se", "org.ifaa.aidl.manager", "io.chaldeaprjkt.gamespace",
        "com.libremobileos.sidebar", "com.infinity.updater", "com.android.bookmarkprovider",
        "com.android.printspooler", "com.android.bips", "com.android.adservices.api",
        "com.android.ondevicepersonalization.services", "com.android.federatedcompute.services",
        "com.android.devicediagnostics", "com.android.managedprovisioning", "com.android.rkpdapp",
        "org.omnirom.omnijaws", "com.android.axion.quicklook", "com.android.healthconnect.controller",
        "com.android.emergency", "com.android.cellbroadcastreceiver", "com.android.cellbroadcastreceiver.module"
    )
    $allPkgs = Invoke-AdbShell "pm list packages -u"
    $userPkgs = Invoke-AdbShell "pm list packages"

    foreach ($pkg in $packagesToDebloat) {
        if ($allPkgs -notmatch "(?m)^package:$([regex]::Escape($pkg))$") { continue }
        if ($userPkgs -notmatch "(?m)^package:$([regex]::Escape($pkg))$") {
            Write-NexCoreLog -Level "DEBUG" -Message "Already removed for user 0: $pkg"
            continue
        }
        if ($PSCmdlet.ShouldProcess($pkg, "pm uninstall -k --user 0")) {
            $res = Invoke-AdbShell "pm uninstall -k --user 0 $pkg"
            if ($res -match "Success") {
                Write-NexCoreLog -Level "SUCCESS" -Message "Removed for user 0: $pkg"
            } else {
                Write-NexCoreLog -Level "WARN" -Message "Package ${pkg}: $res"
            }
        }
    }

    if ($PSCmdlet.ShouldProcess("com.android.devicelockcontroller", "Restrict background appops")) {
        [void](Invoke-AdbShell "cmd appops set com.android.devicelockcontroller RUN_IN_BACKGROUND ignore 2>/dev/null")
        [void](Invoke-AdbShell "cmd appops set com.android.devicelockcontroller RUN_ANY_IN_BACKGROUND ignore 2>/dev/null")
        [void](Invoke-AdbShell "am force-stop com.android.devicelockcontroller 2>/dev/null")
    }

    # [3/6] UI & Graphics Pipeline Tuning
    Write-NexCoreLog -Level "INFO" -Message "[3/6] Disabling blurs & configuring animations ($AnimationScale)..."
    if ($PSCmdlet.ShouldProcess($deviceModel, "Configure Adreno 509 & UI settings")) {
        [void](Invoke-AdbShell "settings put global disable_window_blurs 1")
        [void](Invoke-AdbShell "settings put global window_animation_scale $AnimationScale")
        [void](Invoke-AdbShell "settings put global transition_animation_scale $AnimationScale")
        [void](Invoke-AdbShell "settings put global animator_duration_scale $AnimationScale")
        [void](Invoke-AdbShell "settings put system depth_wallpaper_enabled 0")
        [void](Invoke-AdbShell "settings put secure notification_row_transparency 0")
        [void](Invoke-AdbShell "settings put secure notification_row_transparency_lockscreen 0")
        [void](Invoke-AdbShell "setprop persist.sys.sf.disable_blurs 1 2>/dev/null || true")
        [void](Invoke-AdbShell "settings put secure long_press_timeout 250")
        [void](Invoke-AdbShell "device_config put activity_manager_native_boot use_freezer true")
        Write-NexCoreLog -Level "SUCCESS" -Message "UI compositor, blur disable, animations=$AnimationScale & App Freezer configured."
    }

    # [4/6] Persistent Kernel Memory, ZRAM, Scheduler & I/O Profile
    Write-NexCoreLog -Level "INFO" -Message "[4/6] Installing persistent ZRAM, scheduler & I/O service profile..."
    $serviceScript = @"
#!/system/bin/sh
# Persistent Tulip Android 17 Performance Profile
export PATH=/system/bin:/system/xbin:/vendor/bin:`$PATH

while [ "`$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done
sleep 5

[ -e /proc/sys/vm/swappiness ] && echo 100 > /proc/sys/vm/swappiness 2>/dev/null || true
[ -e /proc/sys/vm/vfs_cache_pressure ] && echo 100 > /proc/sys/vm/vfs_cache_pressure 2>/dev/null || true
[ -e /proc/sys/vm/page-cluster ] && echo 0 > /proc/sys/vm/page-cluster 2>/dev/null || true
[ -e /proc/sys/vm/dirty_ratio ] && echo 10 > /proc/sys/vm/dirty_ratio 2>/dev/null || true
[ -e /proc/sys/vm/dirty_background_ratio ] && echo 5 > /proc/sys/vm/dirty_background_ratio 2>/dev/null || true
[ -e /proc/sys/vm/stat_interval ] && echo 20 > /proc/sys/vm/stat_interval 2>/dev/null || true

if [ -e /sys/block/zram0 ]; then
    swapoff /dev/block/zram0 2>/dev/null || true
    echo 1 > /sys/block/zram0/reset 2>/dev/null || true
    if grep -q "lz4" /sys/block/zram0/comp_algorithm 2>/dev/null; then
        echo lz4 > /sys/block/zram0/comp_algorithm 2>/dev/null || true
    fi
    echo 2684354560 > /sys/block/zram0/disksize 2>/dev/null || true
    mkswap /dev/block/zram0 >/dev/null 2>&1 || true
    swapon -p 32758 /dev/block/zram0 2>/dev/null || swapon /dev/block/zram0 2>/dev/null || true
fi

if [ -e /sys/block/mmcblk0/queue/scheduler ]; then
    echo mq-deadline > /sys/block/mmcblk0/queue/scheduler 2>/dev/null || true
fi
[ -e /sys/block/mmcblk0/queue/read_ahead_kb ] && echo 512 > /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null || true
[ -e /sys/block/mmcblk0/queue/iostats ] && echo 0 > /sys/block/mmcblk0/queue/iostats 2>/dev/null || true

if [ -e /proc/sys/kernel/sched_downmigrate ] && [ -e /proc/sys/kernel/sched_upmigrate ]; then
    sysctl -w kernel.sched_downmigrate=55 >/dev/null 2>&1 || true
    sysctl -w kernel.sched_upmigrate=75 >/dev/null 2>&1 || true
fi
if [ -e /proc/sys/kernel/sched_group_downmigrate ] && [ -e /proc/sys/kernel/sched_group_upmigrate ]; then
    sysctl -w kernel.sched_group_downmigrate=75 >/dev/null 2>&1 || true
    sysctl -w kernel.sched_group_upmigrate=95 >/dev/null 2>&1 || true
fi

settings put global disable_window_blurs 1
settings put global window_animation_scale $AnimationScale
settings put global transition_animation_scale $AnimationScale
settings put global animator_duration_scale $AnimationScale
settings put system depth_wallpaper_enabled 0
settings put secure notification_row_transparency 0
settings put secure notification_row_transparency_lockscreen 0
setprop persist.sys.sf.disable_blurs 1 2>/dev/null || true
settings put secure long_press_timeout 250
device_config put activity_manager_native_boot use_freezer true
"@
    if ($PSCmdlet.ShouldProcess("/data/adb/service.d/99-performance-tuning.sh", "Push and apply kernel tuning script")) {
        $script:SessionTempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("NexCore_TulipOpt_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString("N").Substring(0, 8)))
        New-Item -ItemType Directory -Path $script:SessionTempDir -Force | Out-Null
        $tmpScript = Join-Path $script:SessionTempDir "99-performance-tuning.sh"
        [System.IO.File]::WriteAllText($tmpScript, $serviceScript.Replace("`r`n", "`n"), [System.Text.Encoding]::ASCII)
        & $script:AdbExe push $tmpScript /data/adb/service.d/99-performance-tuning.sh | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "adb push failed with exit code $LASTEXITCODE" }
        [void](Invoke-AdbShell "chmod 755 /data/adb/service.d/99-performance-tuning.sh")
        [void](Invoke-AdbShell "sh /data/adb/service.d/99-performance-tuning.sh")
        Write-NexCoreLog -Level "SUCCESS" -Message "Installed & activated /data/adb/service.d/99-performance-tuning.sh"
    }

    # [5/6] ART AOT Speed Compilation
    if (-not $SkipDexopt) {
        Write-NexCoreLog -Level "INFO" -Message "[5/6] Running ART AOT speed compilation..."
        $corePackages = @(
            "com.android.systemui", "com.android.launcher3", "com.android.settings",
            "com.android.inputmethod.latin", "com.android.phone",
            "com.android.permissioncontroller", "org.lineageos.aperture"
        )
        foreach ($pkg in $corePackages) {
            if ($userPkgs -notmatch "(?m)^package:$([regex]::Escape($pkg))$") { continue }
            if ($PSCmdlet.ShouldProcess($pkg, "cmd package compile -m speed")) {
                $compileRes = Invoke-AdbShell "cmd package compile -m speed $pkg"
                if ($compileRes -match "Success") {
                    Write-NexCoreLog -Level "SUCCESS" -Message "Compiled (speed): $pkg"
                } else {
                    Write-NexCoreLog -Level "WARN" -Message "Compile $($pkg): $compileRes"
                }
            }
        }
    } else {
        Write-NexCoreLog -Level "INFO" -Message "[5/6] ART compilation skipped (-SkipDexopt)."
    }

    # [6/6] Post-optimization verification
    Write-NexCoreLog -Level "INFO" -Message "[6/6] Verifying ZRAM & swap state..."
    $zramDisk = Invoke-AdbShell "cat /sys/block/zram0/disksize 2>/dev/null"
    $zramComp = Invoke-AdbShell "cat /sys/block/zram0/comp_algorithm 2>/dev/null"
    $swapOut  = Invoke-AdbShell "cat /proc/swaps 2>/dev/null"
    $diskBytes = 0L
    [void][long]::TryParse($zramDisk, [ref]$diskBytes)
    $swapActive = ($swapOut -match "zram0")
    $script:Sw.Stop()
    Write-NexCoreLog -Level "SUCCESS" -Message ("ZRAM: {0} MB ({1}) | Active swap: {2} | Completed in {3:N1} ms." -f ([math]::Round($diskBytes / 1MB)), $zramComp, $swapActive, $script:Sw.Elapsed.TotalMilliseconds)
    if (-not $SkipReboot) {
        Write-NexCoreLog -Level "INFO" -Message "Reboot recommended to cleanly re-bind all processes."
    }
    exit 0
} catch {
    Write-NexCoreLog -Level "ERROR" -Message "Optimization failed: $($_.Exception.Message)"
    exit 1
} finally {
    Clear-NexCoreSessionTemp
}
