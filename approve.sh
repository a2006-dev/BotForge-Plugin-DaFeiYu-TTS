#!/system/bin/sh
. "$(dirname "$0")/lib.sh"
if [ "$#" -eq 0 ] && [ -n "${BF_ARGS:-}" ]; then
    set -- $BF_ARGS
fi
need_group
RID="${1:-}"
MID="${2:-}"
if [ -z "$RID" ] || [ -z "$MID" ]; then
    printf '用法：/同意申请 <单号> <申请人openid>\n可先发 /入群申请 拿到这两个值。\n'
    exit 1
fi
R=$(api group.join_review "{\"member_openid\":\"$(esc "$MID")\",\"join_request_id\":\"$(esc "$RID")\",\"op\":\"approve\"}")
if ok_of "$R"; then
    printf '已同意入群申请 %s\n' "$RID"
else
    printf '同意失败：%s\n' "$(err_of "$R")"
    exit 1
fi
