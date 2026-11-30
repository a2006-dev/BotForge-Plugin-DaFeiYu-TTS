#!/system/bin/sh

PLUGIN_DIR="${BF_PLUGIN_DIR:-.}"
DATA_DIR="$PLUGIN_DIR/data"
mkdir -p "$DATA_DIR" 2>/dev/null

SCENE="${BF_EVENT_SCENE:-}"
GROUP_ID="${BF_EVENT_GROUP_OPENID:-}"
MINUTES_DEFAULT="10"

if [ -n "${BF_BRIDGE_SH:-}" ] && [ -f "$BF_BRIDGE_SH" ]; then
    . "$BF_BRIDGE_SH"
fi

api() {
    if ! command -v bf_call >/dev/null 2>&1; then
        printf '桥接不可用：请在 QQ 会话里用机器人指令调用，不要在面板里试跑。\n'
        exit 1
    fi
    bf_call "$1" "$2"
}

ok_of() {
    printf '%s' "$1" | grep -q '"ok":true'
}

err_of() {
    printf '%s' "$1" | sed -n 's/.*"error":"\([^"]*\)".*/\1/p'
}

need_group() {
    if [ "$SCENE" != "group" ] || [ -z "$GROUP_ID" ]; then
        printf '这个操作只能在群里用。\n'
        exit 1
    fi
}

esc() {
    printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

join_ids() {
    printf '%s' "$1" | tr ' ' ',' | sed -e 's/,,*/,/g' -e 's/^,//' -e 's/,$//'
}

pull_args() {
    if [ "$#" -gt 0 ]; then
        return 0
    fi
    if [ -n "${BF_ARGS:-}" ]; then
        set -- $BF_ARGS
    fi
    set -- "$@"
}

bind_minutes() {
    M="$1"
    case "$M" in
        *分钟) M=$(printf '%s' "$M" | sed 's/分钟$//') ;;
        *分) M=$(printf '%s' "$M" | sed 's/分$//') ;;
        *秒) N=$(printf '%s' "$M" | sed 's/秒$//'); M=$(( (${N:-0} + 59) / 60 )); [ "$M" -lt 1 ] && M=1 ;;
        *小时|*时) N=$(printf '%s' "$M" | sed 's/小时$//;s/时$//'); M=$(( ${N:-0} * 60 )) ;;
        *天) N=$(printf '%s' "$M" | sed 's/天$//'); M=$(( ${N:-0} * 1440 )) ;;
    esac
    case "$M" in
        ''|*[!0-9]*) M=$MINUTES_DEFAULT ;;
    esac
    [ "$M" -lt 1 ] && M=1
    [ "$M" -gt 43200 ] && M=43200
    printf '%s' "$M"
}
