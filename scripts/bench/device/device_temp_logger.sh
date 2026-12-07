#!/system/bin/sh
# Background 1 Hz thermal, CPU policy frequency, GPU frequency, cooling, and battery logger.
# Actions: start <out_csv> [interval_sec] | stop | status

SCRIPT_DIR=$(dirname "$0")
. "${SCRIPT_DIR}/lib_common.sh"

ACTION="${1:-status}"
OUT_CSV="${2:-${BENCH_TMP}/temp_trace.csv}"
INTERVAL="${3:-1}"
PID_FILE="${BENCH_TMP}/temp_logger.pid"

case "$ACTION" in
    start)
        if [ -f "$PID_FILE" ]; then
            _old=$(cat "$PID_FILE" 2>&1)
            if [ -n "$_old" ] && kill -0 "$_old" 2>/dev/null; then
                echo "TEMP_LOGGER|status=ALREADY_RUNNING|pid=$_old"
                exit 0
            fi
        fi

        _ref=$(pick_reference_thermal_zone)
        _rpath=$(printf '%s' "$_ref" | sed -n 's/.*REF_ZONE_PATH=\([^|]*\).*/\1/p')
        _rtype=$(printf '%s' "$_ref" | sed -n 's/.*REF_ZONE_TYPE=\([^|]*\).*/\1/p')
        _gpath=$(discover_gpu_freq_path)

        # Build dynamic policy list
        _policies=""
        for _p in /sys/devices/system/cpu/cpufreq/policy*; do
            [ -d "$_p" ] && _policies="${_policies} ${_p}"
        done

        # Header
        _hdr="epoch_ms,elapsed_s,ref_zone_type,ref_temp_c,battery_level,battery_temp_c,charging,gpu_freq"
        for _p in $_policies; do
            _pn=$(basename "$_p")
            _hdr="${_hdr},${_pn}_cur_khz,${_pn}_max_khz"
        done
        for _c in /sys/class/thermal/cooling_device*; do
            [ -d "$_c" ] || continue
            _cn=$(basename "$_c")
            _hdr="${_hdr},${_cn}_state"
        done
        if [ ! -s "$OUT_CSV" ]; then
            printf '%s\n' "$_hdr" > "$OUT_CSV" 2>&1 || exit 2
        fi

        (
            _t0=$(now_ms)
            while true; do
                _t=$(now_ms)
                _el=$(awk -v a="$_t0" -v b="$_t" 'BEGIN{printf "%.2f", (b-a)/1000.0}')
                _tc=$(read_temp_c "$_rpath")
                _bat=$(read_battery_state)
                _bl=$(printf '%s' "$_bat" | sed -n 's/.*BAT_LEVEL=\([^|]*\).*/\1/p')
                _bt=$(printf '%s' "$_bat" | sed -n 's/.*BAT_TEMP_C=\([^|]*\).*/\1/p')
                _bc=$(printf '%s' "$_bat" | sed -n 's/.*BAT_CHARGING=\([^|]*\).*/\1/p')
                if [ "$_gpath" != "MISSING" ] && [ -r "$_gpath" ]; then
                    _gf=$(cat "$_gpath" 2>&1 | tr -d '\r\n')
                else
                    _gf="NA"
                fi
                _row="${_t},${_el},${_rtype},${_tc},${_bl},${_bt},${_bc},${_gf:-NA}"
                for _p in $_policies; do
                    _cc=$(cat "${_p}/scaling_cur_freq" 2>&1 | tr -d '\r\n')
                    _cm=$(cat "${_p}/scaling_max_freq" 2>&1 | tr -d '\r\n')
                    case "$_cc" in ""|*[!0-9]*) _cc="NA" ;; esac
                    case "$_cm" in ""|*[!0-9]*) _cm="NA" ;; esac
                    _row="${_row},${_cc},${_cm}"
                done
                for _c in /sys/class/thermal/cooling_device*; do
                    [ -d "$_c" ] || continue
                    _cs=$(cat "${_c}/cur_state" 2>&1 | tr -d '\r\n')
                    case "$_cs" in ""|*[!0-9]*) _cs="NA" ;; esac
                    _row="${_row},${_cs}"
                done
                printf '%s\n' "$_row" >> "$OUT_CSV"
                sleep "$INTERVAL"
            done
        ) >/dev/null 2>&1 &
        _pid=$!
        echo "$_pid" > "$PID_FILE"
        echo "TEMP_LOGGER|status=STARTED|pid=${_pid}|out=${OUT_CSV}|ref_zone=${_rtype}"
        ;;
    stop)
        if [ -f "$PID_FILE" ]; then
            _pid=$(cat "$PID_FILE" 2>&1)
            if [ -n "$_pid" ]; then
                kill "$_pid" 2>/dev/null
                wait "$_pid" 2>/dev/null
            fi
            rm -f "$PID_FILE"
            echo "TEMP_LOGGER|status=STOPPED|pid=${_pid}"
        else
            echo "TEMP_LOGGER|status=NOT_RUNNING"
        fi
        ;;
    status)
        if [ -f "$PID_FILE" ]; then
            _pid=$(cat "$PID_FILE" 2>&1)
            if [ -n "$_pid" ] && kill -0 "$_pid" 2>/dev/null; then
                echo "TEMP_LOGGER|status=RUNNING|pid=${_pid}"
                exit 0
            fi
        fi
        echo "TEMP_LOGGER|status=STOPPED"
        exit 1
        ;;
    *)
        echo "TEMP_LOGGER|status=ERROR|msg=Unknown action $ACTION"
        exit 2
        ;;
esac
