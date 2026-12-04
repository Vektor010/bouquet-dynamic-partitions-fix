#!/system/bin/sh
# Redmi Note 6 Pro (Tulip) - 4GB RAM & Snapdragon 636 Performance Revival
# Applied on late boot via KernelSU / BakaSU service.d

export PATH=/system/bin:/system/xbin:/vendor/bin:$PATH

# Wait for boot completion
while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done
sleep 5

# 1. Virtual Memory (VM) Optimization for 4GB RAM
[ -e /proc/sys/vm/swappiness ] && echo 100 > /proc/sys/vm/swappiness 2>/dev/null || true
[ -e /proc/sys/vm/vfs_cache_pressure ] && echo 100 > /proc/sys/vm/vfs_cache_pressure 2>/dev/null || true
[ -e /proc/sys/vm/page-cluster ] && echo 0 > /proc/sys/vm/page-cluster 2>/dev/null || true
[ -e /proc/sys/vm/dirty_ratio ] && echo 10 > /proc/sys/vm/dirty_ratio 2>/dev/null || true
[ -e /proc/sys/vm/dirty_background_ratio ] && echo 5 > /proc/sys/vm/dirty_background_ratio 2>/dev/null || true
[ -e /proc/sys/vm/stat_interval ] && echo 20 > /proc/sys/vm/stat_interval 2>/dev/null || true

# 2. ZRAM Optimization (lz4 + 2.5GB) - Toybox swapon requires -p BEFORE device path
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

# 3. Storage I/O Optimization (eMMC 5.1)
if [ -e /sys/block/mmcblk0/queue/scheduler ]; then
    echo mq-deadline > /sys/block/mmcblk0/queue/scheduler 2>/dev/null || true
fi
[ -e /sys/block/mmcblk0/queue/read_ahead_kb ] && echo 512 > /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null || true
[ -e /sys/block/mmcblk0/queue/iostats ] && echo 0 > /sys/block/mmcblk0/queue/iostats 2>/dev/null || true

# 4. WALT/EAS Migration Thresholds (downmigrate MUST be set before upmigrate)
if [ -e /proc/sys/kernel/sched_downmigrate ] && [ -e /proc/sys/kernel/sched_upmigrate ]; then
    sysctl -w kernel.sched_downmigrate=55 >/dev/null 2>&1 || true
    sysctl -w kernel.sched_upmigrate=75 >/dev/null 2>&1 || true
fi
if [ -e /proc/sys/kernel/sched_group_downmigrate ] && [ -e /proc/sys/kernel/sched_group_upmigrate ]; then
    sysctl -w kernel.sched_group_downmigrate=75 >/dev/null 2>&1 || true
    sysctl -w kernel.sched_group_upmigrate=95 >/dev/null 2>&1 || true
fi

# 5. UI Latency, Blur & Animation Optimization
settings put global disable_window_blurs 1
settings put global window_animation_scale 0
settings put global transition_animation_scale 0
settings put global animator_duration_scale 0
settings put system depth_wallpaper_enabled 0
settings put secure notification_row_transparency 0
settings put secure notification_row_transparency_lockscreen 0
setprop persist.sys.sf.disable_blurs 1 2>/dev/null || true
settings put secure long_press_timeout 250
device_config put activity_manager_native_boot use_freezer true
