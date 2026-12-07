#!/system/bin/sh
# Device-side benchmark scenarios for tulip:
# 1) launch_one <pkg> <component> <COLD|WARM> <DROP_CACHES:true|false> <RUN_DIR>
# 2) scroll_settings <RUN_DIR>
# 3) shade_qs <RUN_DIR>
# 4) ram_pressure <TARGET_MB> <RUN_DIR>
# 5) thermal_sustained <DURATION_SEC> <SAMPLE_SEC> <RUN_DIR>

SCRIPT_DIR=$(dirname "$0")
. "${SCRIPT_DIR}/lib_common.sh"
. "${SCRIPT_DIR}/device_ui_actions.sh"

SUBCMD="$1"
shift

capture_gfx_mem_and_errors() {
    _pkg="$1"
    _out_prefix="$2"

    _gfx=$(dumpsys gfxinfo "$_pkg" framestats 2>&1)
    _gfx_rc=$?
    printf '%s\n' "$_gfx" > "${_out_prefix}_gfxinfo.txt"
    echo "COLLECTOR|type=gfxinfo|pkg=${_pkg}|rc=${_gfx_rc}|bytes=$(wc -c < "${_out_prefix}_gfxinfo.txt" 2>/dev/null || echo 0)"

    _mem=$(dumpsys meminfo "$_pkg" 2>&1)
    _mem_rc=$?
    printf '%s\n' "$_mem" > "${_out_prefix}_meminfo.txt"
    echo "COLLECTOR|type=meminfo|pkg=${_pkg}|rc=${_mem_rc}|bytes=$(wc -c < "${_out_prefix}_meminfo.txt" 2>/dev/null || echo 0)"

    _thm=$(dumpsys thermalservice 2>&1)
    _thm_rc=$?
    printf '%s\n' "$_thm" > "${_out_prefix}_thermalservice.txt"
    echo "COLLECTOR|type=thermalservice|rc=${_thm_rc}|bytes=$(wc -c < "${_out_prefix}_thermalservice.txt" 2>/dev/null || echo 0)"

    _lc=$(logcat -d -v threadtime 2>&1 | grep -E "lmkd|ANR in|FATAL EXCEPTION|Fatal signal|Choreographer|am_proc_|am_anr|am_crash" | tail -n 300)
    printf '%s\n' "$_lc" > "${_out_prefix}_logcat_filtered.txt"
    echo "COLLECTOR|type=logcat_filtered|lines=$(wc -l < "${_out_prefix}_logcat_filtered.txt" 2>/dev/null || echo 0)"
}

case "$SUBCMD" in
    launch_one)
        PKG="$1"; COMP="$2"; MODE="$3"; DROP_CACHES="${4:-false}"; OUT_PREFIX="$5"
        mkdir -p "$(dirname "$OUT_PREFIX")" 2>&1 || exit 2

        logcat -c 2>&1
        if [ "$MODE" = "COLD" ]; then
            am force-stop "$PKG" >/dev/null 2>&1
            sleep 0.3
            if [ "$DROP_CACHES" = "true" ]; then
                run_priv "sync && echo 3 > /proc/sys/vm/drop_caches"
                echo "CACHE_DROP|rc=$?"
            fi
        fi

        _rst=$(dumpsys gfxinfo "$PKG" reset 2>&1)
        _t_ts=$(now_iso)
        _am_out=$(am start -W -S "$COMP" 2>&1)
        _am_rc=$?
        if [ "$MODE" = "WARM" ]; then
            # For WARM mode, do NOT use -S after initial warmup; caller guarantees process is in background
            :
        fi
        printf '%s\n' "$_am_out" > "${OUT_PREFIX}_am_start.txt"
        sleep 0.8
        echo "AM_START|pkg=${PKG}|mode=${MODE}|rc=${_am_rc}|ts=${_t_ts}"
        capture_gfx_mem_and_errors "$PKG" "$OUT_PREFIX"
        input keyevent 3 >/dev/null 2>&1
        sleep 0.4
        exit "$_am_rc"
        ;;

    launch_warm_only)
        PKG="$1"; COMP="$2"; OUT_PREFIX="$3"
        mkdir -p "$(dirname "$OUT_PREFIX")" 2>&1 || exit 2
        logcat -c 2>&1
        dumpsys gfxinfo "$PKG" reset >/dev/null 2>&1
        _t_ts=$(now_iso)
        _am_out=$(am start -W "$COMP" 2>&1)
        _am_rc=$?
        printf '%s\n' "$_am_out" > "${OUT_PREFIX}_am_start.txt"
        sleep 0.7
        echo "AM_START|pkg=${PKG}|mode=WARM|rc=${_am_rc}|ts=${_t_ts}"
        capture_gfx_mem_and_errors "$PKG" "$OUT_PREFIX"
        input keyevent 3 >/dev/null 2>&1
        sleep 0.4
        exit "$_am_rc"
        ;;

    scroll_settings)
        OUT_PREFIX="$1"
        mkdir -p "$(dirname "$OUT_PREFIX")" 2>&1 || exit 2
        logcat -c 2>&1
        am force-stop com.android.settings >/dev/null 2>&1
        _am_out=$(am start -W -S com.android.settings/.Settings 2>&1)
        _am_rc=$?
        printf '%s\n' "$_am_out" > "${OUT_PREFIX}_am_start.txt"
        sleep 0.9
        dumpsys gfxinfo com.android.settings reset >/dev/null 2>&1
        scroll_container "down" 240
        sleep 0.4
        scroll_container "down" 240
        sleep 0.4
        scroll_container "up" 240
        sleep 0.5
        # Try opening Display/Battery submenu via UiAutomator text or resource-id (locale-agnostic)
        tap_selector "text" "Display" || tap_selector "text" "Battery" || tap_selector "resource-id" "com.android.settings:id/homepage_title" || tap_selector "resource-id" "android:id/title" || true
        sleep 0.8
        capture_gfx_mem_and_errors "com.android.settings" "$OUT_PREFIX"
        input keyevent 3 >/dev/null 2>&1
        sleep 0.4
        exit "$_am_rc"
        ;;

    shade_qs)
        OUT_PREFIX="$1"
        mkdir -p "$(dirname "$OUT_PREFIX")" 2>&1 || exit 2
        logcat -c 2>&1
        dumpsys gfxinfo com.android.systemui reset >/dev/null 2>&1
        _o1=$(cmd statusbar expand-notifications 2>&1); _rc1=$?
        sleep 0.5
        _o2=$(cmd statusbar expand-settings 2>&1); _rc2=$?
        sleep 0.5
        _o3=$(cmd statusbar collapse 2>&1); _rc3=$?
        sleep 0.4
        echo "STATUSBAR|rc1=${_rc1}|rc2=${_rc2}|rc3=${_rc3}"
        capture_gfx_mem_and_errors "com.android.systemui" "$OUT_PREFIX"
        [ "$_rc1" -eq 0 ] && [ "$_rc2" -eq 0 ] && [ "$_rc3" -eq 0 ] && exit 0 || exit 1
        ;;

    ram_pressure)
        # Requirement 10: Controlled memory load of known MiB size + PSI + ZRAM + lmkd kills.
        TARGET_MB="${1:-768}"
        OUT_PREFIX="$2"
        mkdir -p "$(dirname "$OUT_PREFIX")" 2>&1 || exit 2
        logcat -c 2>&1

        _pre_psi=$(cat /proc/pressure/memory 2>&1 | tr '\n' ';')
        _pre_zram=$(cat /sys/block/zram0/mm_stat 2>&1 | tr -d '\r\n')
        _pre_oom=$(grep -E "oom_kill" /proc/vmstat 2>&1 | awk '{print $2}')

        # Spawn controlled anonymous RSS workers with zero periodic fork noise (blocked pipe wait)
        _pids=""
        _awk_pids=""
        _per_worker=64
        _workers=$((TARGET_MB / _per_worker))
        [ "$_workers" -lt 1 ] && _workers=1
        _i=0
        while [ "$_i" -lt "$_workers" ]; do
            _hold_fifo="${BENCH_TMP}/ram_hold_${_i}.fifo"
            rm -f "$_hold_fifo"
            mkfifo "$_hold_fifo" 2>/dev/null || touch "$_hold_fifo"
            (
                awk -v mb="$_per_worker" -v fifo="$_hold_fifo" 'BEGIN {
                    chunk = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA";
                    while (length(chunk) < 1048576) chunk = chunk chunk;
                    chunk = substr(chunk, 1, 1048576);
                    for (j = 0; j < mb; j++) a[j] = chunk "_" j;
                    getline dummy < fifo;
                }' >/dev/null 2>&1
            ) &
            _pids="${_pids} $!"
            _i=$((_i + 1))
        done

        sleep 4
        # Measure actual resident RSS across spawned awk processes
        _actual_kb=0
        _alive=0
        for _ap in $(ps -A -o PID,NAME 2>/dev/null | awk '$2=="awk"{print $1}'); do
            if [ -r "/proc/${_ap}/status" ]; then
                _rss=$(awk '/^VmRSS:/{print $2}' "/proc/${_ap}/status" 2>/dev/null)
                case "$_rss" in
                    ""|*[!0-9]*) _rss=0 ;;
                esac
                if [ "$_rss" -ge 8192 ]; then
                    _actual_kb=$((_actual_kb + _rss))
                    _alive=$((_alive + 1))
                    _awk_pids="${_awk_pids} $_ap"
                fi
            fi
        done
        _actual_mb=$((_actual_kb / 1024))

        # Test app retention under real measured RAM load
        am start -W -S com.android.settings/.Settings > "${OUT_PREFIX}_settings_under_ram.txt" 2>&1
        _am_rc=$?
        sleep 0.8
        _post_psi=$(cat /proc/pressure/memory 2>&1 | tr '\n' ';')
        _post_zram=$(cat /sys/block/zram0/mm_stat 2>&1 | tr -d '\r\n')
        _post_oom=$(grep -E "oom_kill" /proc/vmstat 2>&1 | awk '{print $2}')
        _lmkd_kills=$(logcat -d 2>&1 | grep -cE "lowmemorykiller|lmkd.*Kill")
        dumpsys meminfo > "${OUT_PREFIX}_sys_meminfo.txt" 2>&1

        for _p in $_awk_pids $_pids; do kill "$_p" 2>/dev/null; done
        rm -f "${BENCH_TMP}"/ram_hold_*.fifo 2>/dev/null
        wait 2>/dev/null

        echo "RAM_PRESSURE|target_mb=${TARGET_MB}|actual_rss_mb=${_actual_mb}|workers_alive=${_alive}/${_workers}|pre_oom=${_pre_oom:-NA}|post_oom=${_post_oom:-NA}|lmkd_log_kills=${_lmkd_kills}|am_rc=${_am_rc}"
        echo "RAM_PSI|pre=${_pre_psi}|post=${_post_psi}"
        echo "RAM_ZRAM|pre=${_pre_zram}|post=${_post_zram}"
        [ "$_actual_mb" -ge $((TARGET_MB / 2)) ] && [ "$_am_rc" -eq 0 ] && exit 0 || exit 1
        ;;

    thermal_sustained)
        # Requirement 11: Sustained 10-20 minute load (600..1200s, default 900s) with time-series telemetry.
        DURATION_SEC="${1:-900}"
        SAMPLE_SEC="${2:-5}"
        OUT_PREFIX="$3"
        mkdir -p "$(dirname "$OUT_PREFIX")" 2>&1 || exit 2

        _cores=$(grep -c '^processor' /proc/cpuinfo 2>/dev/null)
        [ -z "$_cores" ] || [ "$_cores" -lt 1 ] && _cores=8
        _ref=$(pick_reference_thermal_zone)
        _rpath=$(printf '%s' "$_ref" | sed -n 's/.*REF_ZONE_PATH=\([^|]*\).*/\1/p')
        _rtype=$(printf '%s' "$_ref" | sed -n 's/.*REF_ZONE_TYPE=\([^|]*\).*/\1/p')

        _pids=""
        _k=0
        while [ "$_k" -lt "$_cores" ]; do
            sha256sum /dev/zero >/dev/null 2>&1 &
            _pids="${_pids} $!"
            _k=$((_k + 1))
        done

        _csv="${OUT_PREFIX}_thermal_sustained.csv"
        printf 'elapsed_s,ref_zone,temp_c,cpu_policies_cur_max\n' > "$_csv"
        _el=0
        while [ "$_el" -le "$DURATION_SEC" ]; do
            _tc=$(read_temp_c "$_rpath")
            _pstr=""
            for _p in /sys/devices/system/cpu/cpufreq/policy*; do
                [ -d "$_p" ] || continue
                _pn=$(basename "$_p")
                _cc=$(cat "${_p}/scaling_cur_freq" 2>&1 | tr -d '\r\n')
                _cm=$(cat "${_p}/scaling_max_freq" 2>&1 | tr -d '\r\n')
                _pstr="${_pstr}${_pn}:${_cc}/${_cm};"
            done
            printf '%s,%s,%s,%s\n' "$_el" "$_rtype" "$_tc" "$_pstr" >> "$_csv"
            [ "$_el" -ge "$DURATION_SEC" ] && break
            sleep "$SAMPLE_SEC"
            _el=$((_el + SAMPLE_SEC))
        done

        for _p in $_pids; do kill "$_p" 2>/dev/null; done
        wait $_pids 2>/dev/null
        dumpsys thermalservice > "${OUT_PREFIX}_thermalservice_post.txt" 2>&1
        echo "THERMAL_SUSTAINED|duration_s=${DURATION_SEC}|workers=${_cores}|csv=${_csv}"
        exit 0
        ;;

    *)
        echo "SCENARIO_ERROR|msg=Unknown subcommand $SUBCMD"
        exit 2
        ;;
esac
