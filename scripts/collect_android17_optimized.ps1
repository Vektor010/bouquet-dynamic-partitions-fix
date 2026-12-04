#Requires -Version 5.1
<#
.SYNOPSIS
    Collect Android 17 optimized diagnostics for Redmi Note 6 Pro (Tulip) (NexCore Standard).
#>
[CmdletBinding()]
param(
    [switch]$DebugMode
)

$ErrorActionPreference = "Stop"
$script:Sw = [System.Diagnostics.Stopwatch]::StartNew()
$script:EnableDebug = $DebugMode -or ($env:NEXCORE_DEBUG -eq "1")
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

function Invoke-AdbCapture {
    param([string]$ShellCmd)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $res = & $script:AdbExe shell $ShellCmd 2>&1
        return ($res | Out-String).TrimEnd()
    } finally {
        $ErrorActionPreference = $prev
    }
}

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "  NexCore | Tulip Android 17 Optimized Collector v1.1" -ForegroundColor Cyan
Write-Host "======================================================================" -ForegroundColor Cyan

try {
    $script:AdbExe = Resolve-AdbExecutable
    if (-not $script:AdbExe) {
        Write-NexCoreLog -Level "ERROR" -Message "adb.exe not found in PATH or local adb/ folder."
        exit 1
    }

    $repoRoot = Split-Path $PSScriptRoot -Parent
    $outDir = Join-Path $repoRoot "diagnostics\android17_optimized"

    Write-NexCoreLog -Level "INFO" -Message "Checking ADB device connection..."
    $devLines = & $script:AdbExe devices 2>$null
    $devPattern = if ([string]::IsNullOrWhiteSpace($env:ANDROID_SERIAL)) { "device$" } else { "^" + [regex]::Escape($env:ANDROID_SERIAL) + "\s+device$" }
    $dev = $devLines | Select-String $devPattern
    if (-not $dev) {
        Write-NexCoreLog -Level "ERROR" -Message "No authorized ADB device found."
        exit 1
    }

    if (-not (Test-Path -LiteralPath $outDir)) {
        New-Item -ItemType Directory -Path $outDir -Force | Out-Null
    }
    $id = Invoke-AdbCapture "id"
    Write-NexCoreLog -Level "SUCCESS" -Message "Connected as: $id"

    $captures = @(
        @{ Step = "1/9 Packages"; Out = "01_packages_all.txt"; Cmd = "pm list packages -f -u" },
        @{ Step = "1/9 System packages"; Out = "01_packages_system.txt"; Cmd = "pm list packages -s -f" },
        @{ Step = "1/9 3rd-party packages"; Out = "01_packages_3rdparty.txt"; Cmd = "pm list packages -3 -f" },
        @{ Step = "1/9 Disabled packages"; Out = "01_packages_disabled.txt"; Cmd = "pm list packages -d" },
        @{ Step = "2/9 Processes"; Out = "02_ps_efZ.txt"; Cmd = "ps -efZ" },
        @{ Step = "2/9 Meminfo"; Out = "02_dumpsys_meminfo.txt"; Cmd = "dumpsys -t 120 meminfo -a" },
        @{ Step = "2/9 Proc meminfo"; Out = "02_proc_meminfo.txt"; Cmd = "cat /proc/meminfo; echo '--- SWAPS ---'; cat /proc/swaps; echo '--- ZRAM MM_STAT ---'; cat /sys/block/zram0/mm_stat; echo '--- ZRAM STAT ---'; cat /sys/block/zram0/stat" },
        @{ Step = "3/9 PSI & zones"; Out = "03_pressure_and_zones.txt"; Cmd = "echo '=== PSI MEMORY ==='; cat /proc/pressure/memory; echo '=== PSI CPU ==='; cat /proc/pressure/cpu; echo '=== PSI IO ==='; cat /proc/pressure/io; echo '=== VMSTAT ==='; cat /proc/vmstat; echo '=== ZONEINFO ==='; cat /proc/zoneinfo" },
        @{ Step = "3/9 OOM table"; Out = "03_dumpsys_oom.txt"; Cmd = "dumpsys -t 120 meminfo --oom" },
        @{ Step = "4/9 CPU info"; Out = "04_dumpsys_cpuinfo.txt"; Cmd = "dumpsys -t 30 cpuinfo" },
        @{ Step = "4/9 Thermals"; Out = "04_dumpsys_thermals.txt"; Cmd = "dumpsys thermalservice" },
        @{ Step = "4/9 CPU/Thermal details"; Out = "04_cpu_and_thermal_details.txt"; Cmd = "echo '=== CPU FREQUENCIES ==='; for i in 0 1 2 3 4 5 6 7; do echo cpu`$i cur: `$(cat /sys/devices/system/cpu/cpu`$i/cpufreq/scaling_cur_freq 2>/dev/null) gov: `$(cat /sys/devices/system/cpu/cpu`$i/cpufreq/scaling_governor 2>/dev/null); done; echo '=== SCHEDUTIL TUNABLES ==='; cat /sys/devices/system/cpu/cpufreq/policy0/schedutil/* 2>/dev/null; cat /sys/devices/system/cpu/cpufreq/policy4/schedutil/* 2>/dev/null; echo '=== THERMAL ZONES ==='; for tz in /sys/class/thermal/thermal_zone*; do if [ -f `"`$tz/type`" ]; then echo `"`$(cat `$tz/type): `$(cat `$tz/temp 2>/dev/null)`"; fi; done" },
        @{ Step = "5/9 GPU KGSL"; Out = "05_gpu_status.txt"; Cmd = "echo '=== GPU KGSL ==='; cat /sys/class/kgsl/kgsl-3d0/devfreq/cur_freq 2>/dev/null; cat /sys/class/kgsl/kgsl-3d0/devfreq/governor 2>/dev/null; cat /sys/class/kgsl/kgsl-3d0/gpu_busy_percentage 2>/dev/null; cat /sys/class/kgsl/kgsl-3d0/devfreq/available_frequencies 2>/dev/null; cat /sys/class/kgsl/kgsl-3d0/devfreq/available_governors 2>/dev/null" },
        @{ Step = "5/9 SurfaceFlinger"; Out = "05_surfaceflinger.txt"; Cmd = "dumpsys SurfaceFlinger" },
        @{ Step = "5/9 gfxinfo SystemUI"; Out = "05_gfxinfo_systemui.txt"; Cmd = "dumpsys gfxinfo com.android.systemui framestats" },
        @{ Step = "5/9 gfxinfo Launcher3"; Out = "05_gfxinfo_launcher3.txt"; Cmd = "dumpsys gfxinfo com.android.launcher3 framestats" },
        @{ Step = "6/9 Service list"; Out = "06_service_list.txt"; Cmd = "service list" },
        @{ Step = "6/9 Activity services"; Out = "06_activity_services.txt"; Cmd = "dumpsys activity services" },
        @{ Step = "6/9 JobScheduler"; Out = "06_jobscheduler.txt"; Cmd = "dumpsys jobscheduler" },
        @{ Step = "6/9 Alarm"; Out = "06_alarm.txt"; Cmd = "dumpsys alarm" },
        @{ Step = "6/9 DeviceIdle"; Out = "06_deviceidle.txt"; Cmd = "dumpsys deviceidle" },
        @{ Step = "7/9 Power"; Out = "07_power.txt"; Cmd = "dumpsys power" },
        @{ Step = "7/9 Batterystats"; Out = "07_batterystats.txt"; Cmd = "dumpsys batterystats" },
        @{ Step = "8/9 Binder stats"; Out = "08_binder_stats.txt"; Cmd = "cat /dev/binderfs/binder_logs/stats 2>/dev/null || cat /proc/binder/stats 2>/dev/null" },
        @{ Step = "8/9 Binder proxies"; Out = "08_binder_proxies.txt"; Cmd = "dumpsys activity binder-proxies" },
        @{ Step = "8/9 Package dexopt"; Out = "08_package_dexopt.txt"; Cmd = "dumpsys package dexopt" },
        @{ Step = "9/9 ANR list"; Out = "09_anr_list.txt"; Cmd = "ls -la /data/anr/" },
        @{ Step = "9/9 Logcat crash"; Out = "09_logcat_crash.txt"; Cmd = "logcat -d -b crash -t 150" },
        @{ Step = "9/9 Logcat warnings"; Out = "09_logcat_system_warn.txt"; Cmd = "logcat -d -b system -t 300 *:W" },
        @{ Step = "9/9 dmesg"; Out = "09_dmesg_tail.txt"; Cmd = "dmesg | tail -n 250" }
    )

    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    foreach ($c in $captures) {
        Write-NexCoreLog -Level "DEBUG" -Message "Collecting $($c.Step) -> $($c.Out)"
        $txt = Invoke-AdbCapture $c.Cmd
        [System.IO.File]::WriteAllText((Join-Path $outDir $c.Out), $txt, $utf8NoBom)
    }

    Write-NexCoreLog -Level "INFO" -Message "Aggregating core metrics into docs\android17_optimized.txt..."
    $docsDir = Join-Path $repoRoot "docs"
    if (-not (Test-Path -LiteralPath $docsDir)) { New-Item -ItemType Directory -Path $docsDir -Force | Out-Null }
    $optimizedFile = Join-Path $docsDir "android17_optimized.txt"

    $summary = New-Object System.Collections.Generic.List[string]
    $summary.Add("================================================================================")
    $summary.Add("REDMI NOTE 6 PRO (TULIP) - ANDROID 17 OPTIMIZED DIAGNOSTIC AUDIT")
    $summary.Add("Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
    $summary.Add("OS: Android 17 (Project Infinity-X 4.2 bouquet)")
    $summary.Add("Kernel: $(Invoke-AdbCapture 'uname -a')")
    $summary.Add("SELinux: $(Invoke-AdbCapture 'getenforce')")
    $summary.Add("ADB UID: $id")
    $summary.Add("================================================================================")
    $summary.Add("")
    $summary.Add("--- 1. SYSTEM IDENTITY ---")
    $summary.Add("ro.product.model: $(Invoke-AdbCapture 'getprop ro.product.model')")
    $summary.Add("ro.product.device: $(Invoke-AdbCapture 'getprop ro.product.device')")
    $summary.Add("ro.build.display.id: $(Invoke-AdbCapture 'getprop ro.build.display.id')")
    $summary.Add("ro.build.date: $(Invoke-AdbCapture 'getprop ro.build.date')")
    $summary.Add("")
    $summary.Add("--- 2. MEMORY AND ZRAM METRICS ---")
    $summary.Add((Invoke-AdbCapture "free -m"))
    $summary.Add("")
    $summary.Add("ZRAM mm_stat (orig_data_size, compr_data_size, mem_used_total, zero_pages, max_used):")
    $summary.Add((Invoke-AdbCapture "cat /sys/block/zram0/mm_stat 2>/dev/null"))
    $summary.Add("ZRAM comp_algorithm: $(Invoke-AdbCapture 'cat /sys/block/zram0/comp_algorithm 2>/dev/null')")
    $summary.Add("ZRAM disksize: $(Invoke-AdbCapture 'cat /sys/block/zram0/disksize 2>/dev/null')")
    $summary.Add("")
    $summary.Add("--- 3. VIRTUAL MEMORY (VM) TUNABLES ---")
    $summary.Add("vm.swappiness: $(Invoke-AdbCapture 'cat /proc/sys/vm/swappiness')")
    $summary.Add("vm.vfs_cache_pressure: $(Invoke-AdbCapture 'cat /proc/sys/vm/vfs_cache_pressure')")
    $summary.Add("vm.page-cluster: $(Invoke-AdbCapture 'cat /proc/sys/vm/page-cluster')")
    $summary.Add("vm.dirty_ratio: $(Invoke-AdbCapture 'cat /proc/sys/vm/dirty_ratio')")
    $summary.Add("vm.dirty_background_ratio: $(Invoke-AdbCapture 'cat /proc/sys/vm/dirty_background_ratio')")
    $summary.Add("vm.stat_interval: $(Invoke-AdbCapture 'cat /proc/sys/vm/stat_interval')")
    $summary.Add("")
    $summary.Add("--- 4. PRESSURE STALL INFORMATION (PSI) ---")
    $summary.Add("Memory Pressure:")
    $summary.Add((Invoke-AdbCapture "cat /proc/pressure/memory"))
    $summary.Add("CPU Pressure:")
    $summary.Add((Invoke-AdbCapture "cat /proc/pressure/cpu"))
    $summary.Add("IO Pressure:")
    $summary.Add((Invoke-AdbCapture "cat /proc/pressure/io"))
    $summary.Add("")
    $summary.Add("--- 5. STORAGE I/O METRICS ---")
    $summary.Add("mmcblk0 scheduler: $(Invoke-AdbCapture 'cat /sys/block/mmcblk0/queue/scheduler 2>/dev/null')")
    $summary.Add("mmcblk0 read_ahead_kb: $(Invoke-AdbCapture 'cat /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null')")
    $summary.Add("")
    $summary.Add("--- 6. TOP 25 RAM CONSUMERS (PSS) ---")
    $summary.Add((Invoke-AdbCapture "dumpsys -t 30 meminfo | head -n 45"))
    $summary.Add("")
    $summary.Add("--- 7. CPU UTILIZATION ---")
    $summary.Add((Invoke-AdbCapture "dumpsys -t 30 cpuinfo | head -n 35"))
    $summary.Add("")
    $summary.Add("--- 8. GRAPHICS & FRAME PACING ---")
    $summary.Add("SystemUI 50th/90th/95th GPU percentile:")
    $summary.Add((Invoke-AdbCapture "dumpsys gfxinfo com.android.systemui | grep -E 'percentile|Janky|Total frames|Number'"))
    $summary.Add("Launcher3 50th/90th/95th GPU percentile:")
    $summary.Add((Invoke-AdbCapture "dumpsys gfxinfo com.android.launcher3 | grep -E 'percentile|Janky|Total frames|Number'"))
    $summary.Add("")
    $summary.Add("--- 9. BATTERY & THERMALS ---")
    $summary.Add((Invoke-AdbCapture "dumpsys battery"))
    $summary.Add("================================================================================")

    [System.IO.File]::WriteAllLines($optimizedFile, $summary, $utf8NoBom)
    $script:Sw.Stop()
    Write-NexCoreLog -Level "SUCCESS" -Message ("Optimized audit complete -> $optimizedFile ({0:N1} ms)." -f $script:Sw.Elapsed.TotalMilliseconds)
    exit 0
} catch {
    Write-NexCoreLog -Level "ERROR" -Message "Optimized audit failed: $($_.Exception.Message)"
    exit 1
}
