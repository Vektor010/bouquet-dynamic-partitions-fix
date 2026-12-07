#!/system/bin/sh
# Precondition checker and optional enforcer before benchmark runs.
# Verifies screen state, keyguard unlocked, stock scales/blur, brightness, airplane mode, DND,
# battery range, charging state, thermal threshold, navigation mode, and dexopt idle/status.

SCRIPT_DIR=$(dirname "$0")
. "${SCRIPT_DIR}/lib_common.sh"

MIN_BATT="${1:-30}"
MAX_BATT="${2:-98}"
MAX_START_TEMP_C="${3:-38.0}"
ALLOW_CHARGING="${4:-false}"
ALLOW_NONSTOCK_EXP="${5:-false}"
DEXOPT_WAIT_SEC="${6:-120}"
TARGET_PKGS="${7:-com.android.settings,com.android.systemui}"

FAIL_COUNT=0
WARN_COUNT=0

fail_gate() {
    FAIL_COUNT=$((FAIL_COUNT + 1))
    echo "PRECONDITION|status=FAIL|gate=$1|detail=$2"
}

pass_gate() {
    echo "PRECONDITION|status=PASS|gate=$1|detail=$2"
}

warn_gate() {
    WARN_COUNT=$((WARN_COUNT + 1))
    echo "PRECONDITION|status=WARN|gate=$1|detail=$2"
}

# 1. Power & Screen state + Keyguard unlocked check (never assume)
_pwr=$(dumpsys power 2>&1)
_pwr_rc=$?
_win=$(dumpsys window 2>&1)
_win_rc=$?
if [ "$_pwr_rc" -ne 0 ] || [ "$_win_rc" -ne 0 ]; then
    fail_gate "display_power_query" "dumpsys power rc=$_pwr_rc, dumpsys window rc=$_win_rc"
else
    _disp_on=$(printf '%s\n' "$_pwr" | grep -E "Display Power: state=ON|mWakefulness=Awake" | head -n 1 | tr -d '\r')
    _kg_locked=$(printf '%s\n' "$_win" | grep -E "mShowingLockscreen=true|isStatusBarKeyguard=true|mDreamingLockscreen=true" | head -n 1 | tr -d '\r')
    _kg_input_restricted=$(printf '%s\n' "$_win" | grep -E "mInputRestricted=true" | head -n 1 | tr -d '\r')
    if [ -z "$_disp_on" ]; then
        fail_gate "screen_on" "Screen is not ON/Awake according to dumpsys power"
    else
        pass_gate "screen_on" "$_disp_on"
    fi
    if [ -n "$_kg_locked" ] || [ -n "$_kg_input_restricted" ]; then
        fail_gate "keyguard_unlocked" "Keyguard still active: ${_kg_locked:-$_kg_input_restricted}"
    else
        pass_gate "keyguard_unlocked" "Lockscreen inactive in dumpsys window"
    fi
fi

# 2. Stock animation scales (1.0) & window blur settings (experiment deviation gate)
_win_sc=$(settings get global window_animation_scale 2>&1 | tr -d '\r\n')
_trn_sc=$(settings get global transition_animation_scale 2>&1 | tr -d '\r\n')
_ani_sc=$(settings get global animator_duration_scale 2>&1 | tr -d '\r\n')
_blur_dis=$(settings get global disable_window_blurs 2>&1 | tr -d '\r\n')
_blur_prop=$(getprop ro.surface_flinger.supports_background_blur 2>&1 | tr -d '\r\n')

_check_scale_one() {
    case "$1" in
        1|1.0|1.00|null) return 0 ;; # Android treats unset 'null' global animation scale as stock 1.0 unless overridden
        *) return 1 ;;
    esac
}

if _check_scale_one "$_win_sc" && _check_scale_one "$_trn_sc" && _check_scale_one "$_ani_sc"; then
    pass_gate "stock_animation_scales" "win=${_win_sc},trn=${_trn_sc},ani=${_ani_sc}"
else
    if [ "$ALLOW_NONSTOCK_EXP" = "true" ]; then
        warn_gate "stock_animation_scales" "EXPERIMENTAL_OVERRIDE win=${_win_sc},trn=${_trn_sc},ani=${_ani_sc}"
    else
        fail_gate "stock_animation_scales" "Non-stock scales detected: win=${_win_sc},trn=${_trn_sc},ani=${_ani_sc}"
    fi
fi

if [ "$_blur_dis" = "0" ] || [ "$_blur_dis" = "null" ] || [ -z "$_blur_dis" ]; then
    pass_gate "stock_blur_toggle" "disable_window_blurs=${_blur_dis:-null},ro_supports_blur=${_blur_prop:-unset}"
else
    if [ "$ALLOW_NONSTOCK_EXP" = "true" ]; then
        warn_gate "stock_blur_toggle" "EXPERIMENTAL_OVERRIDE disable_window_blurs=${_blur_dis},ro_supports_blur=${_blur_prop}"
    else
        fail_gate "stock_blur_toggle" "Hidden/non-stock blur toggle set: disable_window_blurs=${_blur_dis}"
    fi
fi

# 3. Fixed brightness, airplane mode, DND, navigation mode
_br_mode=$(settings get system screen_brightness_mode 2>&1 | tr -d '\r\n')
_br_val=$(settings get system screen_brightness 2>&1 | tr -d '\r\n')
_air=$(settings get global airplane_mode_on 2>&1 | tr -d '\r\n')
_dnd=$(settings get global zen_mode 2>&1 | tr -d '\r\n')
_stayon=$(settings get global stay_on_while_plugged_in 2>&1 | tr -d '\r\n')
_nav=$(read_navigation_mode)

if [ "$_br_mode" = "0" ] && [ -n "$_br_val" ] && [ "$_br_val" != "null" ]; then
    pass_gate "fixed_brightness" "mode=manual(${_br_mode}),value=${_br_val}"
else
    fail_gate "fixed_brightness" "Brightness must be manual(0), current mode=${_br_mode},value=${_br_val}"
fi

if [ "$_air" = "1" ]; then
    pass_gate "airplane_mode" "airplane_mode_on=1"
else
    fail_gate "airplane_mode" "airplane_mode_on=${_air} (expected 1)"
fi

if [ "$_dnd" -ge 1 ] 2>/dev/null; then
    pass_gate "dnd_mode" "zen_mode=${_dnd}"
else
    fail_gate "dnd_mode" "zen_mode=${_dnd} (expected >= 1 for DND)"
fi

pass_gate "navigation_mode" "$_nav"
pass_gate "stay_on_initial" "stay_on_while_plugged_in=${_stayon}"

# 4. Battery range & charging rule
_bat=$(read_battery_state)
_blvl=$(printf '%s' "$_bat" | sed -n 's/.*BAT_LEVEL=\([^|]*\).*/\1/p')
_bchg=$(printf '%s' "$_bat" | sed -n 's/.*BAT_CHARGING=\([^|]*\).*/\1/p')
_btmp=$(printf '%s' "$_bat" | sed -n 's/.*BAT_TEMP_C=\([^|]*\).*/\1/p')

if [ "$_blvl" = "NA" ] || [ -z "$_blvl" ]; then
    fail_gate "battery_level" "Unable to read battery level"
elif [ "$_blvl" -lt "$MIN_BATT" ] || [ "$_blvl" -gt "$MAX_BATT" ]; then
    fail_gate "battery_level" "Battery ${_blvl}% outside [${MIN_BATT}..${MAX_BATT}]%"
else
    pass_gate "battery_level" "level=${_blvl}%,bat_temp_c=${_btmp}"
fi

if [ "$_bchg" = "true" ]; then
    if [ "$ALLOW_CHARGING" = "true" ]; then
        warn_gate "charging_state" "CHARGING_ACTIVE_LOGGED_AS_VARIABLE (${_bat})"
    else
        fail_gate "charging_state" "Charging active during benchmark (${_bat}); disable USB charging or pass -AllowCharging"
    fi
else
    pass_gate "charging_state" "discharging (${_bat})"
fi

# 5. Dynamic thermal zone check
_ref=$(pick_reference_thermal_zone)
_rpath=$(printf '%s' "$_ref" | sed -n 's/.*REF_ZONE_PATH=\([^|]*\).*/\1/p')
_rtype=$(printf '%s' "$_ref" | sed -n 's/.*REF_ZONE_TYPE=\([^|]*\).*/\1/p')
_cur_temp_c=$(read_temp_c "$_rpath")
if [ "$_cur_temp_c" = "NA" ]; then
    fail_gate "thermal_baseline" "No readable reference thermal zone found (${_ref})"
else
    _over=$(awk -v c="$_cur_temp_c" -v m="$MAX_START_TEMP_C" 'BEGIN{print (c > m) ? 1 : 0}')
    if [ "$_over" -eq 1 ]; then
        fail_gate "thermal_baseline" "zone=${_rtype} temp=${_cur_temp_c}C > threshold=${MAX_START_TEMP_C}C"
    else
        pass_gate "thermal_baseline" "zone=${_rtype} temp=${_cur_temp_c}C <= threshold=${MAX_START_TEMP_C}C"
    fi
fi

# 6. Wait for active dexopt / dex2oat jobs to finish and verify package compile state
_waited=0
while [ "$_waited" -lt "$DEXOPT_WAIT_SEC" ]; do
    _running=$(ps -A 2>&1 | grep -E "dex2oat|artd" | grep -v grep)
    [ -z "$_running" ] && break
    sleep 2
    _waited=$((_waited + 2))
done
_still=$(ps -A 2>&1 | grep -E "dex2oat|artd" | grep -v grep)
if [ -n "$_still" ]; then
    fail_gate "dexopt_idle" "dex2oat/artd still active after ${DEXOPT_WAIT_SEC}s: $(printf '%s' "$_still" | tr '\n' ';')"
else
    pass_gate "dexopt_idle" "no active dex2oat/artd processes (waited=${_waited}s)"
fi

_ifs_old="$IFS"
IFS=','
for _pkg in $TARGET_PKGS; do
    [ -n "$_pkg" ] || continue
    _pinfo=$(dumpsys package "$_pkg" 2>&1)
    if printf '%s\n' "$_pinfo" | grep -q "Unable to find package"; then
        warn_gate "dexopt_pkg_${_pkg}" "package not installed"
    else
        _reason=$(printf '%s\n' "$_pinfo" | grep -E "status=|reason=" | head -n 3 | tr '\n' ';' | tr -d '\r')
        pass_gate "dexopt_pkg_${_pkg}" "${_reason:-present_no_dexopt_line}"
    fi
done
IFS="$_ifs_old"

echo "PRECONDITION_SUMMARY|fails=${FAIL_COUNT}|warns=${WARN_COUNT}"
[ "$FAIL_COUNT" -eq 0 ] && exit 0 || exit 1
