#!/system/bin/sh
. "$(dirname "$0")/lib.sh"
R=$(api bot.info '{}')
if ! ok_of "$R"; then
    printf '桥接不可用：%s\n' "$(err_of "$R")"
    exit 1
fi
NAME=$(printf '%s' "$R" | sed -n 's/.*"name":"\([^"]*\)".*/\1/p')
printf '机器人：%s\n场景：%s\n群：%s\n\n' "${NAME:-?}" "${SCENE:-?}" "${GROUP_ID:-非群聊}"
cat <<'TIP'
可用指令：
  /禁言 <openid...> [时长]   例 10分、1小时、600秒，默认 10 分
  /解禁 <openid...>
  /踢 <openid...>            单次最多 20 人
  /撤回 [消息id]             省略则撤回触发消息
  /入群申请                 列出待审批
  /同意申请 <单号> <openid>
  /拒绝申请 <单号> <openid> [理由]

要求：机器人为群管理员，且已开通对应接口。
TIP
