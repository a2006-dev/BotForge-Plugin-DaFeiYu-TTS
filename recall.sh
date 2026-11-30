#!/system/bin/sh
. "$(dirname "$0")/lib.sh"
if [ "$#" -eq 0 ] && [ -n "${BF_ARGS:-}" ]; then
    set -- $BF_ARGS
fi
need_group
MSG="${1:-}"
if [ -n "$MSG" ]; then
    R=$(api group.recall "{\"message_id\":\"$(esc "$MSG")\"}")
else
    R=$(api group.recall '{}')
fi
if ok_of "$R"; then
    printf '已撤回。\n'
else
    printf '撤回失败：%s\n（QQ 限 2 分钟内且需管理员）\n' "$(err_of "$R")"
    exit 1
fi
