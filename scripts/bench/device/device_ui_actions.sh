#!/system/bin/sh
# UiAutomator selector-based UI action helper (resource-id, text, content-desc, scrollable bounds).
# Never uses blind hardcoded coordinates silently; logs COORDINATE_FALLBACK explicitly if UiAutomator fails.

SCRIPT_DIR=$(dirname "$0")
. "${SCRIPT_DIR}/lib_common.sh"

XML_DUMP="${BENCH_TMP}/ui_dump.xml"

dump_ui_tree() {
    rm -f "$XML_DUMP"
    _out=$(uiautomator dump "$XML_DUMP" 2>&1)
    _rc=$?
    if [ "$_rc" -eq 0 ] && [ -s "$XML_DUMP" ]; then
        return 0
    fi
    _out2=$(uiautomator dump --compressed "$XML_DUMP" 2>&1)
    _rc2=$?
    if [ "$_rc2" -eq 0 ] && [ -s "$XML_DUMP" ]; then
        return 0
    fi
    echo "UI_DUMP_ERROR|rc1=${_rc}|msg1=$(printf '%s' "$_out" | tr '\r\n' ' ')|rc2=${_rc2}|msg2=$(printf '%s' "$_out2" | tr '\r\n' ' ')"
    return 1
}

# Parse bounds="[x1,y1][x2,y2]" matching attr=value (resource-id, text, content-desc, scrollable).
find_center_by_selector() {
    _mode="$1"   # resource-id | text | content-desc | scrollable
    _needle="$2"
    [ -s "$XML_DUMP" ] || return 1
    tr '>' '\n' < "$XML_DUMP" | awk -v mode="$_mode" -v needle="$_needle" '
    BEGIN { found=0 }
    {
        if (found) next;
        pat = "";
        if (mode == "resource-id") pat = "resource-id=\"" needle "\"";
        else if (mode == "text") pat = "text=\"" needle "\"";
        else if (mode == "content-desc") pat = "content-desc=\"" needle "\"";
        else if (mode == "scrollable") pat = "scrollable=\"true\"";
        if (pat != "" && index($0, pat) > 0) {
            if (match($0, /bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"/)) {
                b = substr($0, RSTART, RLENGTH);
                gsub(/bounds="\[|\]"/, "", b);
                gsub(/\]\[/, ",", b);
                split(b, c, ",");
                if (length(c[1]) > 0 && length(c[4]) > 0) {
                    cx = int((c[1] + c[3]) / 2);
                    cy = int((c[2] + c[4]) / 2);
                    printf "%d %d %d %d %d %d\n", cx, cy, c[1], c[2], c[3], c[4];
                    found = 1;
                }
            }
        }
    }'
}

# Usage: tap_selector <resource-id|text|content-desc> <value> [fallback_x] [fallback_y]
tap_selector() {
    _mode="$1"
    _val="$2"
    _fx="$3"
    _fy="$4"

    if dump_ui_tree; then
        _res=$(find_center_by_selector "$_mode" "$_val")
        if [ -n "$_res" ]; then
            set -- $_res
            _x="$1"; _y="$2"
            _tap_out=$(input tap "$_x" "$_y" 2>&1)
            _rc=$?
            echo "UI_ACTION|op=tap|method=UIAUTOMATOR|selector=${_mode}:${_val}|xy=${_x},${_y}|rc=${_rc}"
            return "$_rc"
        fi
    fi

    if [ -n "$_fx" ] && [ -n "$_fy" ]; then
        _tap_out=$(input tap "$_fx" "$_fy" 2>&1)
        _rc=$?
        echo "UI_ACTION|op=tap|method=COORDINATE_FALLBACK|selector=${_mode}:${_val}|xy=${_fx},${_fy}|rc=${_rc}|note=selector_not_found_in_uiautomator"
        return "$_rc"
    fi

    echo "UI_ACTION|op=tap|method=FAILED|selector=${_mode}:${_val}|rc=1"
    return 1
}

# Scroll inside first scrollable container discovered via UiAutomator (or fallback to screen ratios).
# Usage: scroll_container <down|up> [duration_ms]
scroll_container() {
    _dir="${1:-down}"
    _dur="${2:-240}"
    _method="UIAUTOMATOR"
    _coords=""

    if dump_ui_tree; then
        _res=$(find_center_by_selector "scrollable" "true")
        if [ -n "$_res" ]; then
            set -- $_res
            _x="$1"; _y1="$4"; _y2="$6"
            _h=$((_y2 - _y1))
            if [ "$_h" -gt 100 ]; then
                _top=$((_y1 + (_h / 5)))
                _bot=$((_y2 - (_h / 5)))
                _coords="$_x $_bot $_x $_top"
                [ "$_dir" = "up" ] && _coords="$_x $_top $_x $_bot"
            fi
        fi
    fi

    if [ -z "$_coords" ]; then
        _method="COORDINATE_FALLBACK"
        _wm=$(wm size 2>&1 | grep -oE "[0-9]+x[0-9]+" | tail -n 1)
        _w=$(echo "$_wm" | cut -d'x' -f1)
        _h=$(echo "$_wm" | cut -d'x' -f2)
        [ -z "$_w" ] && _w=1080
        [ -z "$_h" ] && _h=2280
        _x=$((_w / 2))
        _top=$((_h / 4))
        _bot=$(( (_h * 3) / 4 ))
        _coords="$_x $_bot $_x $_top"
        [ "$_dir" = "up" ] && _coords="$_x $_top $_x $_bot"
    fi

    set -- $_coords
    _sw_out=$(input swipe "$1" "$2" "$3" "$4" "$_dur" 2>&1)
    _rc=$?
    echo "UI_ACTION|op=scroll_${_dir}|method=${_method}|coords=$1,$2->$3,$4|dur=${_dur}|rc=${_rc}"
    return "$_rc"
}

case "${1:-}" in
    tap) shift; tap_selector "$@" ;;
    scroll) shift; scroll_container "$@" ;;
esac
