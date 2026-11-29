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
        $output = & adb shell $Cmd 2>&1
        return ($output | Out-String).Trim()
    } finally {
        $ErrorActionPreference = $prev
    }
}

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "  NexCore | Tulip Android 17 Rollback Engine v1.2" -ForegroundColor Cyan
Write-Host "======================================================================" -ForegroundColor Cyan

try {
    $adbCmd = Get-Command "adb" -ErrorAction SilentlyContinue
    if (-not $adbCmd) {
        Write-NexCoreLog -Level "ERROR" -Message "adb.exe not found in PATH."
        exit 1
    }

    Write-NexCoreLog -Level "INFO" -Message "[1/5] Checking ADB connection & root access..."
    $devices = (& adb devices 2>$null) | Select-String "device$"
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

    # [2/5] Restore packages (query active packages once for fallback lookup)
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
                Write-NexCoreLog -Level "WARN" -Message "Could not restore ${pkg}: $res"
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
        [void](Invoke-AdbShell "settings put secure long_press_timeout 400")
        [void](Invoke-AdbShell "device_config put activity_manager_native_boot use_freezer false")
        Write-NexCoreLog -Level "SUCCESS" -Message "Stock UI preferences restored."
    }

    # [4/5] Remove persistent service.d script & restore stock kernel params
    Write-NexCoreLog -Level "INFO" -Message "[4/5] Restoring stock kernel ZRAM & I/O parameters..."
    $stockRestoreScript = @"
if [ -e /sys/block/zram0 ]; then
    swapoff /dev/block/zram0 2>/dev/null
    echo 1 > /sys/block/zram0/reset 2>/dev/null
    if grep -q "lzo-rle" /sys/block/zram0/comp_algorithm; then
        echo lzo-rle > /sys/block/zram0/comp_algorithm
    fi
    echo 1932735283 > /sys/block/zram0/disksize
    mkswap /dev/block/zram0 2>/dev/null
    swapon /dev/block/zram0 2>/dev/null
fi
echo 60 > /proc/sys/vm/swappiness
echo 100 > /proc/sys/vm/vfs_cache_pressure
echo 3 > /proc/sys/vm/page-cluster
echo 20 > /proc/sys/vm/dirty_ratio
echo 10 > /proc/sys/vm/dirty_background_ratio
echo 1 > /proc/sys/vm/stat_interval
if [ -e /sys/block/mmcblk0/queue/scheduler ]; then
    echo none > /sys/block/mmcblk0/queue/scheduler 2>/dev/null
    echo 128 > /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null
fi
"@
    if ($PSCmdlet.ShouldProcess("/data/adb/service.d/99-performance-tuning.sh", "Remove tuning script & restore kernel")) {
        [void](Invoke-AdbShell "rm -f /data/adb/service.d/99-performance-tuning.sh")
        $script:SessionTempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("NexCore_TulipRestore_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString("N").Substring(0, 8)))
        New-Item -ItemType Directory -Path $script:SessionTempDir -Force | Out-Null
        $tmpRestore = Join-Path $script:SessionTempDir "restore_stock.sh"
        [System.IO.File]::WriteAllText($tmpRestore, $stockRestoreScript.Replace("`r`n", "`n"), [System.Text.Encoding]::ASCII)
        & adb push $tmpRestore /data/local/tmp/restore_stock.sh | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "adb push failed with exit code $LASTEXITCODE" }
        [void](Invoke-AdbShell "sh /data/local/tmp/restore_stock.sh")
        [void](Invoke-AdbShell "rm -f /data/local/tmp/restore_stock.sh")
        Write-NexCoreLog -Level "SUCCESS" -Message "Stock ZRAM & I/O restored."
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
        & adb reboot
    }
    exit 0
} catch {
    Write-NexCoreLog -Level "ERROR" -Message "Rollback failed: $($_.Exception.Message)"
    exit 1
} finally {
    Clear-NexCoreSessionTemp
}
