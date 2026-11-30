#!/system/bin/sh
. "$(dirname "$0")/lib.sh"
if [ "$#" -eq 0 ] && [ -n "${BF_ARGS:-}" ]; then
    set -- $BF_ARGS
fi
need_group
RID="${1:-}"
MID="${2:-}"
REASON="${3:-}"
if [ -z "$RID" ] || [ -z "$MID" ]; then
    printf '用法：/拒绝申请 <单号> <申请人openid> [理由]\n可先发 /入群申请 拿到这两个值。\n'
    exit 1
fi
R=$(api group.join_review "{\"member_openid\":\"$(esc "$MID")\",\"join_request_id\":\"$(esc "$RID")\",\"op\":\"decline\",\"reject_reason\":\"$(esc "$REASON")\"}")
if ok_of "$R"; then
    printf '已拒绝入群申请 %s\n' "$RID"
else
    printf '拒绝失败：%s\n' "$(err_of "$R")"
    exit 1
fi
