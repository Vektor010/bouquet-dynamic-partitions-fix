#!/system/bin/sh
# Common device-side utilities and dynamic hardware discovery for tulip benchmark suite.
# Strict POSIX sh: never hardcode sysfs thermal/cpu paths, never substitute 0 for missing metrics.

BENCH_TMP="/data/local/tmp/tulip_bench"
mkdir -p "$BENCH_TMP" 2>&1 || exit 2

now_ms() {
    _ts=$(date +%s%3N 2>&1)
    _rc=$?
    case "$_ts" in
        ""|*[!0-9]*)
            if [ -r /proc/uptime ]; then
                awk '{printf "%.0f\n", $1 * 1000}' /proc/uptime 2>&1
            else
                _sec=$(date +%s 2>&1)
                echo "${_sec}000"
            fi
            ;;
        *)
            [ "$_rc" -eq 0 ] && echo "$_ts" || echo "0"
            ;;
    esac
}

now_iso() {
    date "+%Y-%m-%dT%H:%M:%S%z" 2>&1
}

# Run command safely, capture stdout+stderr (2>&1), check exit code.
run_checked() {
    _label="$1"
    shift
    _out=$("$@" 2>&1)
    _rc=$?
    if [ "$_rc" -ne 0 ]; then
        echo "CMD_ERROR|label=${_label}|rc=${_rc}|msg=$(printf '%s' "$_out" | tr '\r\n' '  ')"
        return "$_rc"
    fi
    printf '%s\n' "$_out"
    return 0
}

check_root_mode() {
    _uid=$(id -u 2>&1)
    if [ "$_uid" = "0" ]; then
        echo "direct_uid0"
        return 0
    fi
    if command -v su >/dev/null 2>&1; then
        _su_uid=$(su -c "id -u" 2>&1)
        _su_rc=$?
        if [ "$_su_rc" -eq 0 ] && [ "$_su_uid" = "0" ]; then
            echo "su"
            return 0
        fi
    fi
    echo "none"
    return 1
}

run_priv() {
    _cmd="$1"
    _rmode=$(check_root_mode)
    case "$_rmode" in
        direct_uid0) sh -c "$_cmd" 2>&1 ;;
        su) su -c "$_cmd" 2>&1 ;;
        *)
            echo "PRIV_ERROR|root_unavailable|cmd=$_cmd"
            return 13
            ;;
    esac
}

# Dynamic thermal zone discovery by type (never hardcode thermal_zone11/13).
# Prints lines: ZONE|id=thermal_zoneX|type=<type>|path=/sys/class/thermal/thermal_zoneX/temp
discover_thermal_zones() {
    _found=0
    for _z in /sys/class/thermal/thermal_zone*; do
        [ -d "$_z" ] || continue
        _found=1
        _name=$(basename "$_z")
        if [ -r "${_z}/type" ]; then
            _type=$(cat "${_z}/type" 2>&1 | tr -d '\r\n')
        else
            _type="UNREADABLE"
        fi
        if [ -r "${_z}/temp" ]; then
            _readable="true"
        else
            _readable="false"
        fi
        echo "THERMAL_ZONE|name=${_name}|type=${_type}|readable=${_readable}|path=${_z}/temp"
    done
    if [ "$_found" -eq 0 ]; then
        echo "THERMAL_ZONE_ERROR|msg=No thermal_zone entries found in /sys/class/thermal"
        return 1
    fi
    return 0
}

# Pick primary reference thermal zones dynamically by priority list of type substrings.
# Outputs: REF_ZONE_PATH=<path> REF_ZONE_TYPE=<type> (or MISSING if none readable).
pick_reference_thermal_zone() {
    _best_path=""
    _best_type=""
    _prio=999
    for _z in /sys/class/thermal/thermal_zone*; do
        [ -d "$_z" ] || continue
        [ -r "${_z}/type" ] && [ -r "${_z}/temp" ] || continue
        _t=$(cat "${_z}/type" 2>&1 | tr -d '\r\n')
        _raw=$(cat "${_z}/temp" 2>&1 | tr -d '\r\n')
        case "$_raw" in
            ""|*[!0-9-]*) continue ;;
        esac
        _cur_prio=999
        case "$_t" in
            *quiet*|*skin*) _cur_prio=1 ;;
            *xo-therm*|*xo_therm*) _cur_prio=2 ;;
            *cpu-0-0*|*tsens_tz_sensor0*|*apc*|*cpuss*) _cur_prio=3 ;;
            *cpu*|*cluster*|*soc*) _cur_prio=4 ;;
            battery) _cur_prio=5 ;;
        esac
        if [ "$_cur_prio" -lt "$_prio" ]; then
            _prio="$_cur_prio"
            _best_path="${_z}/temp"
            _best_type="$_t"
        fi
    done
    if [ -n "$_best_path" ]; then
        echo "REF_ZONE_PATH=${_best_path}|REF_ZONE_TYPE=${_best_type}"
        return 0
    fi
    echo "REF_ZONE_PATH=MISSING|REF_ZONE_TYPE=MISSING"
    return 1
}

# Read single thermal zone in Celsius (string with 1 decimal). Outputs NA on error.
read_temp_c() {
    _tpath="$1"
    if [ -z "$_tpath" ] || [ ! -r "$_tpath" ]; then
        echo "NA"
        return 1
    fi
    _raw=$(cat "$_tpath" 2>&1 | tr -d '\r\n')
    _rc=$?
    if [ "$_rc" -ne 0 ]; then
        echo "NA"
        return 1
    fi
    case "$_raw" in
        ""|*[!0-9-]*)
            echo "NA"
            return 1
            ;;
    esac
    awk -v v="$_raw" 'BEGIN {
        if (v >= 1000 || v <= -1000) printf "%.1f", v / 1000.0;
        else if (v >= 150 || v <= -150) printf "%.1f", v / 10.0;
        else printf "%.1f", v * 1.0;
    }'
    return 0
}

# Dynamic CPU cluster discovery via cpufreq policy directories.
discover_cpu_policies() {
    _found=0
    for _p in /sys/devices/system/cpu/cpufreq/policy*; do
        [ -d "$_p" ] || continue
        _found=1
        _pname=$(basename "$_p")
        _rel=$(cat "${_p}/related_cpus" 2>&1 | tr -d '\r\n' | tr ' ' ',')
        _cur=$(cat "${_p}/scaling_cur_freq" 2>&1 | tr -d '\r\n')
        _max=$(cat "${_p}/scaling_max_freq" 2>&1 | tr -d '\r\n')
        _min=$(cat "${_p}/scaling_min_freq" 2>&1 | tr -d '\r\n')
        _gov=$(cat "${_p}/scaling_governor" 2>&1 | tr -d '\r\n')
        echo "CPU_POLICY|name=${_pname}|cpus=${_rel}|cur_khz=${_cur}|min_khz=${_min}|max_khz=${_max}|gov=${_gov}|path=${_p}"
    done
    if [ "$_found" -eq 0 ]; then
        echo "CPU_POLICY_ERROR|msg=No cpufreq policy directories found"
        return 1
    fi
    return 0
}

# Dynamic cooling device discovery.
discover_cooling_devices() {
    for _c in /sys/class/thermal/cooling_device*; do
        [ -d "$_c" ] || continue
        _cname=$(basename "$_c")
        _ctype=$(cat "${_c}/type" 2>&1 | tr -d '\r\n')
        _cur=$(cat "${_c}/cur_state" 2>&1 | tr -d '\r\n')
        _max=$(cat "${_c}/max_state" 2>&1 | tr -d '\r\n')
        echo "COOLING_DEV|name=${_cname}|type=${_ctype}|cur=${_cur}|max=${_max}|path=${_c}"
    done
}

# Dynamic GPU frequency path discovery (kgsl or devfreq).
discover_gpu_freq_path() {
    for _gp in \
        /sys/class/kgsl/kgsl-3d0/devfreq/cur_freq \
        /sys/class/kgsl/kgsl-3d0/gpuclk \
        /sys/class/devfreq/*kgsl*/cur_freq; do
        if [ -r "$_gp" ]; then
            echo "$_gp"
            return 0
        fi
    done
    echo "MISSING"
    return 1
}

read_battery_state() {
    _bout=$(dumpsys battery 2>&1)
    _rc=$?
    if [ "$_rc" -ne 0 ] || [ -z "$_bout" ]; then
        echo "BAT_LEVEL=NA|BAT_TEMP_C=NA|BAT_CHARGING=NA|BAT_STATUS=ERR"
        return 1
    fi
    _lvl=$(printf '%s\n' "$_bout" | awk -F': ' '/level:/{print $2; exit}' | tr -d '\r')
    _bt=$(printf '%s\n' "$_bout" | awk -F': ' '/temperature:/{print $2; exit}' | tr -d '\r')
    _ac=$(printf '%s\n' "$_bout" | awk -F': ' '/AC powered:/{print $2; exit}' | tr -d '\r')
    _usb=$(printf '%s\n' "$_bout" | awk -F': ' '/USB powered:/{print $2; exit}' | tr -d '\r')
    _wls=$(printf '%s\n' "$_bout" | awk -F': ' '/Wireless powered:/{print $2; exit}' | tr -d '\r')
    _btemp_c="NA"
    if [ -n "$_bt" ]; then
        _btemp_c=$(awk -v t="$_bt" 'BEGIN{printf "%.1f", t/10.0}')
    fi
    _chg="false"
    if [ "$_ac" = "true" ] || [ "$_usb" = "true" ] || [ "$_wls" = "true" ]; then
        _chg="true"
    fi
    echo "BAT_LEVEL=${_lvl:-NA}|BAT_TEMP_C=${_btemp_c}|BAT_CHARGING=${_chg}|AC=${_ac}|USB=${_usb}|WIRELESS=${_wls}"
    return 0
}

read_navigation_mode() {
    _nav_setting=$(settings get secure navigation_mode 2>&1 | tr -d '\r\n')
    _ov=$(cmd overlay list 2>&1 | grep -E "^\[\x\] .*navigation" | tr '\n' ';' | sed 's/;$//')
    if [ -z "$_ov" ]; then
        _ov=$(cmd overlay list 2>&1 | grep -E "^\[x\] .*navigation|com\.android\.internal\.systemui\.navbar" | tr '\n' ';' | sed 's/;$//')
    fi
    _mode="unknown"
    case "$_nav_setting" in
        0) _mode="3button" ;;
        1) _mode="2button" ;;
        2) _mode="gestural" ;;
        *)
            case "$_ov" in
                *gestural*) _mode="gestural" ;;
                *threebutton*) _mode="3button" ;;
                *twobutton*) _mode="2button" ;;
            esac
            ;;
    esac
    echo "NAV_MODE=${_mode}|NAV_SETTING=${_nav_setting}|NAV_OVERLAY=${_ov:-none}"
}
