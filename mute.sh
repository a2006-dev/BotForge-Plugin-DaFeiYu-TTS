#!/system/bin/sh
. "$(dirname "$0")/lib.sh"
if [ "$#" -eq 0 ] && [ -n "${BF_ARGS:-}" ]; then
    set -- $BF_ARGS
fi
need_group
MEMBERS=$(join_ids "${1:-}")
if [ -z "$MEMBERS" ]; then
    printf '用法：/禁言 <成员openid...> [时长]\n例：/禁言 A1B2 10分\n'
    exit 1
fi
MIN=$(bind_minutes "${2:-$MINUTES_DEFAULT}")
R=$(api group.mute "{\"members\":\"$(esc "$MEMBERS")\",\"seconds\":$((MIN * 60))}")
if ok_of "$R"; then
    printf '已禁言 %d 分钟。\n成员：%s\n' "$MIN" "$MEMBERS"
else
    printf '禁言失败：%s\n' "$(err_of "$R")"
    exit 1
fi
