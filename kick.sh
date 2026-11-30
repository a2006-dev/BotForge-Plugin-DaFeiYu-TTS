#!/system/bin/sh
. "$(dirname "$0")/lib.sh"
if [ "$#" -eq 0 ] && [ -n "${BF_ARGS:-}" ]; then
    set -- $BF_ARGS
fi
need_group
MEMBERS=$(join_ids "$*")
if [ -z "$MEMBERS" ]; then
    printf '用法：/踢 <成员openid...>\n'
    exit 1
fi
R=$(api group.kick "{\"members\":\"$(esc "$MEMBERS")\"}")
if ok_of "$R"; then
    printf '已移出群聊。\n成员：%s\n' "$MEMBERS"
else
    printf '移出失败：%s\n' "$(err_of "$R")"
    exit 1
fi
