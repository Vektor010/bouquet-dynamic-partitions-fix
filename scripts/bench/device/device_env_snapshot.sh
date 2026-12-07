#!/system/bin/sh
# Captures device, ROM, kernel, thermal, CPU policy, navigation, and app compilation snapshot.

SCRIPT_DIR=$(dirname "$0")
. "${SCRIPT_DIR}/lib_common.sh"

TARGET_PKGS="${1:-com.android.settings,com.android.systemui,org.lineageos.aperture,org.lineageos.glimpse,com.android.documentsui,com.android.dialer,com.android.deskclock,com.android.calculator2}"

echo "=== SESSION_IDENTITY ==="
echo "timestamp=$(now_iso)"
echo "epoch_ms=$(now_ms)"
echo "ro.build.fingerprint=$(getprop ro.build.fingerprint 2>&1 | tr -d '\r\n')"
echo "ro.build.display.id=$(getprop ro.build.display.id 2>&1 | tr -d '\r\n')"
echo "ro.build.version.release=$(getprop ro.build.version.release 2>&1 | tr -d '\r\n')"
echo "ro.build.version.sdk=$(getprop ro.build.version.sdk 2>&1 | tr -d '\r\n')"
echo "ro.build.version.security_patch=$(getprop ro.build.version.security_patch 2>&1 | tr -d '\r\n')"
echo "ro.product.device=$(getprop ro.product.device 2>&1 | tr -d '\r\n')"
echo "ro.soc.model=$(getprop ro.soc.model 2>&1 | tr -d '\r\n')"
echo "kernel_uname=$(uname -a 2>&1 | tr -d '\r\n')"
echo "selinux=$(getenforce 2>&1 | tr -d '\r\n')"
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id 2>&1 | tr -d '\r\n')"
echo "root_mode=$(check_root_mode)"
echo "$(read_navigation_mode)"
echo "scale_window=$(settings get global window_animation_scale 2>&1 | tr -d '\r\n')"
echo "scale_transition=$(settings get global transition_animation_scale 2>&1 | tr -d '\r\n')"
echo "scale_animator=$(settings get global animator_duration_scale 2>&1 | tr -d '\r\n')"
echo "disable_window_blurs=$(settings get global disable_window_blurs 2>&1 | tr -d '\r\n')"
echo "supports_background_blur=$(getprop ro.surface_flinger.supports_background_blur 2>&1 | tr -d '\r\n')"
echo "screen_brightness=$(settings get system screen_brightness 2>&1 | tr -d '\r\n')"
echo "screen_brightness_mode=$(settings get system screen_brightness_mode 2>&1 | tr -d '\r\n')"
echo "airplane_mode_on=$(settings get global airplane_mode_on 2>&1 | tr -d '\r\n')"
echo "zen_mode=$(settings get global zen_mode 2>&1 | tr -d '\r\n')"
echo "stay_on_while_plugged_in=$(settings get global stay_on_while_plugged_in 2>&1 | tr -d '\r\n')"
echo "zram_disksize=$(cat /sys/block/zram0/disksize 2>&1 | tr -d '\r\n')"
echo "zram_comp_algorithm=$(cat /sys/block/zram0/comp_algorithm 2>&1 | tr -d '\r\n')"

echo "=== DYNAMIC_HARDWARE_TOPOLOGY ==="
discover_cpu_policies
discover_thermal_zones
pick_reference_thermal_zone
discover_cooling_devices
echo "GPU_FREQ_PATH=$(discover_gpu_freq_path)"

echo "=== TARGET_PACKAGES ==="
_ifs_old="$IFS"
IFS=','
for _pkg in $TARGET_PKGS; do
    [ -n "$_pkg" ] || continue
    _dump=$(dumpsys package "$_pkg" 2>&1)
    if printf '%s\n' "$_dump" | grep -q "Unable to find package"; then
        echo "PKG|name=${_pkg}|installed=false"
    else
        _ver=$(printf '%s\n' "$_dump" | awk -F'=' '/versionName=/{print $2; exit}' | tr -d '\r ')
        _vcode=$(printf '%s\n' "$_dump" | grep -m1 "versionCode=" | sed 's/.*versionCode=\([0-9]*\).*/\1/' | tr -d '\r ')
        _dex=$(printf '%s\n' "$_dump" | grep -E "status=|reason=" | head -n 2 | tr '\n' ' ' | tr -d '\r' | sed 's/  */ /g')
        _launcher=$(cmd package resolve-activity --brief -c android.intent.category.LAUNCHER "$_pkg" 2>&1 | tail -n 1 | tr -d '\r\n')
        echo "PKG|name=${_pkg}|installed=true|versionName=${_ver:-NA}|versionCode=${_vcode:-NA}|launcher=${_launcher:-NA}|dexopt=${_dex:-NA}"
    fi
done
IFS="$_ifs_old"
