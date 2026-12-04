#Requires -Version 5.1
<#
.SYNOPSIS
    Redmi Note 6 Pro (Tulip) - Android 17 Rollback Engine (NexCore Standard).
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [switch]$ResetDexopt,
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
    if ((Split-Path -Leaf $candidate) -notlike "NexCore_TulipRestore_*") { return }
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
Write-Host "  NexCore | Tulip Android 17 Rollback Engine v1.3" -ForegroundColor Cyan
Write-Host "======================================================================" -ForegroundColor Cyan

try {
    $script:AdbExe = Resolve-AdbExecutable
    if (-not $script:AdbExe) {
        Write-NexCoreLog -Level "ERROR" -Message "adb.exe not found in PATH or local adb/ folder."
        exit 1
    }

    Write-NexCoreLog -Level "INFO" -Message "[1/5] Checking ADB connection & root access..."
    $devLines = & $script:AdbExe devices 2>$null
    $devPattern = if ([string]::IsNullOrWhiteSpace($env:ANDROID_SERIAL)) { "device$" } else { "^" + [regex]::Escape($env:ANDROID_SERIAL) + "\s+device$" }
    $devices = $devLines | Select-String $devPattern
    if (-not $devices) {
        Write-NexCoreLog -Level "ERROR" -Message "No authorized ADB device detected!"
        exit 1
    }

    $deviceModel = Invoke-AdbShell "getprop ro.product.device"
    $buildVersion = Invoke-AdbShell "getprop ro.build.version.release"
    $supportedCodenames = @("tulip", "twolip", "bouquet")
    if ($supportedCodenames -notcontains $deviceModel.ToLower().Trim()) {
        Write-NexCoreLog -Level "ERROR" -Message "Unsupported codename '$deviceModel'. Aborting rollback."
        exit 1
    }

    $idStr = Invoke-AdbShell "id"
    if ($idStr -notmatch "uid=0\(root\)") {
        Write-NexCoreLog -Level "ERROR" -Message "ADB root privileges not available ($idStr)."
        exit 1
    }
    Write-NexCoreLog -Level "SUCCESS" -Message "Connected to $deviceModel (Android $buildVersion) as root."

    # [2/5] Restore packages
    Write-NexCoreLog -Level "INFO" -Message "[2/5] Restoring debloated packages..."
    $packagesToRestore = @(
        "com.android.se", "org.ifaa.aidl.manager", "io.chaldeaprjkt.gamespace",
        "com.libremobileos.sidebar", "com.infinity.updater", "com.android.bookmarkprovider",
        "com.android.printspooler", "com.android.bips", "com.android.adservices.api",
        "com.android.ondevicepersonalization.services", "com.android.federatedcompute.services",
        "com.android.devicediagnostics", "com.android.managedprovisioning", "com.android.rkpdapp",
        "org.omnirom.omnijaws", "com.android.axion.quicklook", "com.android.healthconnect.controller",
        "com.android.emergency", "com.android.cellbroadcastreceiver", "com.android.cellbroadcastreceiver.module"
    )
    $userPkgs = Invoke-AdbShell "pm list packages"

    foreach ($pkg in $packagesToRestore) {
        if ($userPkgs -match "(?m)^package:$([regex]::Escape($pkg))$") {
            Write-NexCoreLog -Level "DEBUG" -Message "Already installed: $pkg"
            continue
        }
        if ($PSCmdlet.ShouldProcess($pkg, "cmd package install-existing")) {
            $res = Invoke-AdbShell "cmd package install-existing $pkg"
            if ($res -match "installed for user: 0") {
                Write-NexCoreLog -Level "SUCCESS" -Message "Restored: $pkg"
            } else {
                Write-NexCoreLog -Level "WARN" -Message "Could not restore $($pkg): $res"
            }
        }
    }

    if ($PSCmdlet.ShouldProcess("com.android.devicelockcontroller", "Reset appops")) {
        [void](Invoke-AdbShell "cmd appops set com.android.devicelockcontroller RUN_IN_BACKGROUND default 2>/dev/null")
        [void](Invoke-AdbShell "cmd appops set com.android.devicelockcontroller RUN_ANY_IN_BACKGROUND default 2>/dev/null")
    }

    # [3/5] Restore stock UI & graphics
    Write-NexCoreLog -Level "INFO" -Message "[3/5] Restoring stock UI settings..."
    if ($PSCmdlet.ShouldProcess($deviceModel, "Restore stock UI settings")) {
        [void](Invoke-AdbShell "settings put global disable_window_blurs 0")
        [void](Invoke-AdbShell "settings put global window_animation_scale 1.0")
        [void](Invoke-AdbShell "settings put global transition_animation_scale 1.0")
        [void](Invoke-AdbShell "settings put global animator_duration_scale 1.0")
        [void](Invoke-AdbShell "settings delete system depth_wallpaper_enabled 2>/dev/null || true")
        [void](Invoke-AdbShell "settings delete secure notification_row_transparency 2>/dev/null || true")
        [void](Invoke-AdbShell "settings delete secure notification_row_transparency_lockscreen 2>/dev/null || true")
        [void](Invoke-AdbShell "setprop persist.sys.sf.disable_blurs 0 2>/dev/null || true")
        [void](Invoke-AdbShell "settings put secure long_press_timeout 400")
        [void](Invoke-AdbShell "device_config put activity_manager_native_boot use_freezer false")
        Write-NexCoreLog -Level "SUCCESS" -Message "Stock UI preferences restored."
    }

    # [4/5] Remove persistent service.d script & restore stock kernel params
    Write-NexCoreLog -Level "INFO" -Message "[4/5] Restoring stock kernel ZRAM, scheduler & I/O parameters..."
    $stockRestoreScript = @"
export PATH=/system/bin:/system/xbin:/vendor/bin:`$PATH
if [ -e /sys/block/zram0 ]; then
    swapoff /dev/block/zram0 2>/dev/null || true
    echo 1 > /sys/block/zram0/reset 2>/dev/null || true
    if grep -q "lzo-rle" /sys/block/zram0/comp_algorithm 2>/dev/null; then
        echo lzo-rle > /sys/block/zram0/comp_algorithm 2>/dev/null || true
    fi
    echo 1932735283 > /sys/block/zram0/disksize 2>/dev/null || true
    mkswap /dev/block/zram0 >/dev/null 2>&1 || true
    swapon /dev/block/zram0 2>/dev/null || true
fi
[ -e /proc/sys/vm/swappiness ] && echo 60 > /proc/sys/vm/swappiness 2>/dev/null || true
[ -e /proc/sys/vm/vfs_cache_pressure ] && echo 100 > /proc/sys/vm/vfs_cache_pressure 2>/dev/null || true
[ -e /proc/sys/vm/page-cluster ] && echo 3 > /proc/sys/vm/page-cluster 2>/dev/null || true
[ -e /proc/sys/vm/dirty_ratio ] && echo 20 > /proc/sys/vm/dirty_ratio 2>/dev/null || true
[ -e /proc/sys/vm/dirty_background_ratio ] && echo 10 > /proc/sys/vm/dirty_background_ratio 2>/dev/null || true
[ -e /proc/sys/vm/stat_interval ] && echo 1 > /proc/sys/vm/stat_interval 2>/dev/null || true
if [ -e /sys/block/mmcblk0/queue/scheduler ]; then
    echo none > /sys/block/mmcblk0/queue/scheduler 2>/dev/null || true
fi
[ -e /sys/block/mmcblk0/queue/read_ahead_kb ] && echo 128 > /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null || true
[ -e /sys/block/mmcblk0/queue/iostats ] && echo 1 > /sys/block/mmcblk0/queue/iostats 2>/dev/null || true
if [ -e /proc/sys/kernel/sched_downmigrate ] && [ -e /proc/sys/kernel/sched_upmigrate ]; then
    sysctl -w kernel.sched_upmigrate=96 >/dev/null 2>&1 || true
    sysctl -w kernel.sched_downmigrate=90 >/dev/null 2>&1 || true
fi
if [ -e /proc/sys/kernel/sched_group_downmigrate ] && [ -e /proc/sys/kernel/sched_group_upmigrate ]; then
    sysctl -w kernel.sched_group_upmigrate=140 >/dev/null 2>&1 || true
    sysctl -w kernel.sched_group_downmigrate=120 >/dev/null 2>&1 || true
fi
"@
    if ($PSCmdlet.ShouldProcess("/data/adb/service.d/99-performance-tuning.sh", "Remove tuning script & restore kernel")) {
        [void](Invoke-AdbShell "rm -f /data/adb/service.d/99-performance-tuning.sh")
        $script:SessionTempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("NexCore_TulipRestore_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString("N").Substring(0, 8)))
        New-Item -ItemType Directory -Path $script:SessionTempDir -Force | Out-Null
        $tmpRestore = Join-Path $script:SessionTempDir "restore_stock.sh"
        [System.IO.File]::WriteAllText($tmpRestore, $stockRestoreScript.Replace("`r`n", "`n"), [System.Text.Encoding]::ASCII)
        & $script:AdbExe push $tmpRestore /data/local/tmp/restore_stock.sh | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "adb push failed with exit code $LASTEXITCODE" }
        [void](Invoke-AdbShell "sh /data/local/tmp/restore_stock.sh")
        [void](Invoke-AdbShell "rm -f /data/local/tmp/restore_stock.sh")
        Write-NexCoreLog -Level "SUCCESS" -Message "Stock ZRAM, scheduler & I/O restored."
    }

    # [5/5] Optional ART reset
    if ($ResetDexopt) {
        Write-NexCoreLog -Level "INFO" -Message "[5/5] Resetting ART compilation caches..."
        $corePackages = @(
            "com.android.systemui", "com.android.launcher3", "com.android.settings",
            "com.android.inputmethod.latin", "com.android.phone",
            "com.android.permissioncontroller", "org.lineageos.aperture"
        )
        foreach ($pkg in $corePackages) {
            if ($PSCmdlet.ShouldProcess($pkg, "cmd package compile --reset")) {
                [void](Invoke-AdbShell "cmd package compile --reset $pkg")
                Write-NexCoreLog -Level "DEBUG" -Message "Reset ART compilation for: $pkg"
            }
        }
    } else {
        Write-NexCoreLog -Level "INFO" -Message "[5/5] ART reset skipped."
    }

    $script:Sw.Stop()
    Write-NexCoreLog -Level "SUCCESS" -Message ("Baseline configuration restored ({0:N1} ms)." -f $script:Sw.Elapsed.TotalMilliseconds)
    if (-not $SkipReboot -and $PSCmdlet.ShouldProcess($deviceModel, "adb reboot")) {
        Write-NexCoreLog -Level "INFO" -Message "Rebooting device..."
        & $script:AdbExe reboot
    }
    exit 0
} catch {
    Write-NexCoreLog -Level "ERROR" -Message "Rollback failed: $($_.Exception.Message)"
    exit 1
} finally {
    Clear-NexCoreSessionTemp
}
