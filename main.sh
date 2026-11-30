#!/system/bin/sh
set -u
BASE="https://tts.licoai.tech/tts-api"
KEY="${BF_CFG_API_KEY:-}"
VOICE="${BF_CFG_VOICE:-fish-luoli-mengmei}"
TOOL="${BF_TOOL_NAME:-}"
ARGS="${BF_TOOL_ARGS:-}"
OUTDIR="${BF_PACKAGE_DIR:-.}/out"

have_curl() {
    command -v curl >/dev/null 2>&1
}

have_python() {
    command -v python3 >/dev/null 2>&1
}

need_key() {
    if [ -z "$KEY" ]; then
        echo "错误：未配置 API Key，请在扩展详情页的配置里填写"
        exit 1
    fi
}

say_code() {
    case "$1" in
        401) echo "错误：密钥无效" ;;
        403) echo "错误：密钥不可用或已过期" ;;
        402) echo "错误：本周合成额度已用完" ;;
        429) echo "错误：请求过于频繁，请稍后再试" ;;
        000) echo "错误：无法连接 tts.licoai.tech，请检查网络" ;;
        *) echo "错误：接口返回状态码 $1" ;;
    esac
}

json_text() {
    if have_python; then
        printf '%s' "${ARGS:-{\}}" | python3 -c 'import json,sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(2)
t = d.get("text")
if not isinstance(t, str) or not t.strip():
    sys.exit(3)
sys.stdout.write(t)' 2>/dev/null
        return $?
    fi
    printf '%s' "${ARGS:-{\}}" | sed -n 's/.*"text"[[:space:]]*:[[:space:]]*"\(.*\)".*/\1/p'
}

fetch() {
    if have_curl; then
        curl -sS -m 30 -w '\n%{http_code}' -H "Authorization: Bearer $KEY" "$1" 2>/dev/null
    else
        python3 - "$1" "$KEY" <<'PYEOF'
import sys, urllib.request, urllib.error
url, key = sys.argv[1:3]
req = urllib.request.Request(url)
req.add_header("Authorization", "Bearer " + key)
try:
    with urllib.request.urlopen(req, timeout=30) as r:
        sys.stdout.write(r.read().decode("utf-8", "replace"))
        sys.stdout.write("\n" + str(r.status))
except urllib.error.HTTPError as e:
    sys.stdout.write("\n" + str(e.code))
except Exception:
    sys.stdout.write("\n000")
PYEOF
    fi
}

case "$TOOL" in
    tts_speak)
        need_key
        TEXT=$(json_text)
        RC=$?
        if [ "$RC" -ne 0 ] || [ -z "$TEXT" ]; then
            echo "错误：缺少 text 参数"
            exit 1
        fi
        if ! have_curl && ! have_python; then
            echo "错误：系统缺少 curl 与 python3，无法合成语音"
            exit 1
        fi
        mkdir -p "$OUTDIR" 2>/dev/null
        TMP="$OUTDIR/.tts_$$.part"
        ESC=$(printf '%s' "$TEXT" | sed 's/\\/\\\\/g; s/"/\\"/g')
        if have_curl; then
            CODE=$(printf '{"text":"%s","voice":"%s","format":"wav"}' "$ESC" "$VOICE" \
                | curl -sS -m 120 -o "$TMP" -w '%{http_code}' \
                    -H "Authorization: Bearer $KEY" \
                    -H 'Content-Type: application/json; charset=utf-8' \
                    --data-binary @- "$BASE/v1/speech" 2>/dev/null)
        else
            CODE=$(python3 - "$BASE/v1/speech" "$KEY" "$TEXT" "$VOICE" "$TMP" <<'PYEOF'
import json, sys, urllib.request, urllib.error
url, key, text, voice, out = sys.argv[1:6]
body = json.dumps({"text": text, "voice": voice, "format": "wav"},
                  ensure_ascii=False).encode("utf-8")
req = urllib.request.Request(url, data=body, method="POST")
req.add_header("Authorization", "Bearer " + key)
req.add_header("Content-Type", "application/json; charset=utf-8")
try:
    with urllib.request.urlopen(req, timeout=120) as r:
        data = r.read()
        code = r.status
except urllib.error.HTTPError as e:
    print(e.code)
    sys.exit(0)
except Exception:
    print("000")
    sys.exit(0)
open(out, "wb").write(data)
print(code)
PYEOF
)
        fi
        if [ "$CODE" != "200" ]; then
            rm -f "$TMP" 2>/dev/null
            say_code "$CODE"
            exit 1
        fi
        MAGIC=$(head -c 4 "$TMP" 2>/dev/null)
        if [ "$MAGIC" != "RIFF" ]; then
            rm -f "$TMP" 2>/dev/null
            echo "错误：响应不是 WAV 音频"
            exit 1
        fi
        FINAL="$OUTDIR/dafeiyu-$(date +%s)-$$.wav"
        mv -f "$TMP" "$FINAL" 2>/dev/null || cp -f "$TMP" "$FINAL"
        rm -f "$TMP" 2>/dev/null
        echo "$FINAL"
        ;;
    tts_voices)
        need_key
        if ! have_curl && ! have_python; then
            echo "错误：系统缺少 curl 与 python3，无法查询音色"
            exit 1
        fi
        BODY=$(fetch "$BASE/v1/voices")
        CODE=$(printf '%s' "$BODY" | tail -n 1)
        if [ "$CODE" != "200" ]; then
            say_code "$CODE"
            exit 1
        fi
        if have_python; then
            printf '%s' "$BODY" | sed '$d' | python3 -c 'import json,sys
d = json.load(sys.stdin)
for v in d.get("voices", []):
    print(str(v.get("id", "")) + "\t" + str(v.get("name", "")))' 2>/dev/null
        else
            printf '%s' "$BODY" | sed '$d'
        fi
        ;;
    tts_usage)
        need_key
        if ! have_curl && ! have_python; then
            echo "错误：系统缺少 curl 与 python3，无法查询用量"
            exit 1
        fi
        BODY=$(fetch "$BASE/v1/usage")
        CODE=$(printf '%s' "$BODY" | tail -n 1)
        if [ "$CODE" != "200" ]; then
            say_code "$CODE"
            exit 1
        fi
        if have_python; then
            printf '%s' "$BODY" | sed '$d' | python3 -c 'import json,sys
d = json.load(sys.stdin)
p = d.get("plan") or {}
u = p.get("used_s")
r = p.get("remaining_s")
print("已用 %s 秒" % (u if u is not None else "未知"))
print("本周剩余 %s" % ("不限量" if r is None else str(r) + " 秒"))' 2>/dev/null
        else
            printf '%s' "$BODY" | sed '$d'
        fi
        ;;
    *)
        echo "错误：未知工具 $TOOL"
        exit 1
        ;;
esac
