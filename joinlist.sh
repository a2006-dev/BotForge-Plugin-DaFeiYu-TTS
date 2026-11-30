#!/system/bin/sh
. "$(dirname "$0")/lib.sh"
need_group
R=$(api group.join_list '{"limit":20}')
if ! ok_of "$R"; then
    printf '拉取失败：%s\n' "$(err_of "$R")"
    exit 1
fi
TOTAL=$(printf '%s' "$R" | grep -o '"join_request_id"' | wc -l | tr -d ' ')
if [ "${TOTAL:-0}" -eq 0 ]; then
    printf '当前没有待审批的入群申请。\n'
    exit 0
fi
printf '待审批 %s 条：\n' "$TOTAL"
printf '%s' "$R" | tr '{' '\n' | grep 'join_request_id' | while read -r LINE; do
    MID=$(printf '%s' "$LINE" | sed -n 's/.*"member_openid":"\([^"]*\)".*/\1/p')
    RID=$(printf '%s' "$LINE" | sed -n 's/.*"join_request_id":"\([^"]*\)".*/\1/p')
    NICK=$(printf '%s' "$LINE" | sed -n 's/.*"nickname":"\([^"]*\)".*/\1/p')
    [ -z "$RID" ] && continue
    [ -z "$NICK" ] && NICK="$MID"
    printf '\n· %s\n  openid: %s\n  单号: %s\n  /同意申请 %s %s\n  /拒绝申请 %s %s [理由]\n' "$NICK" "$MID" "$RID" "$RID" "$MID" "$RID" "$MID"
done
