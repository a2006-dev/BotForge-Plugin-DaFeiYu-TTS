#!/system/bin/sh
set -u

PLUGIN_DIR="${BF_PLUGIN_DIR:-.}"
DATA_DIR="$PLUGIN_DIR/data"
RULES_FILE="$DATA_DIR/rules.tsv"
HITS_FILE="$DATA_DIR/hits.tsv"
MEMBERS_FILE="$DATA_DIR/members.tsv"

TOOL_NAME="${BF_TOOL_NAME:-}"
TOOL_ARGS="${BF_TOOL_ARGS:-}"
CFG_LIMIT="${BF_CFG_HIT_LIMIT:-20}"
CFG_ACTION="${BF_CFG_DEFAULT_ACTION:-remind}"

ensure_data() {
    mkdir -p "$DATA_DIR" 2>/dev/null
    [ -f "$RULES_FILE" ] || : > "$RULES_FILE"
    [ -f "$HITS_FILE" ] || : > "$HITS_FILE"
    [ -f "$MEMBERS_FILE" ] || : > "$MEMBERS_FILE"
}

json_unescape() {
    printf '%s' "$1" | sed -e 's/\\n/ /g' -e 's/\\r/ /g' -e 's/\\t/ /g' \
        -e 's/\\"/"/g' -e 's/\\\\/\\/g'
}

arg_str() {
    RAW=$(printf '%s' "$TOOL_ARGS" | sed -n 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
    if [ -z "$RAW" ]; then
        RAW=$(printf '%s' "$TOOL_ARGS" | sed -n 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p')
    fi
    json_unescape "$RAW"
}

arg_num() {
    RAW=$(printf '%s' "$TOOL_ARGS" | sed -n 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"\{0,1\}\([0-9][0-9]*\).*/\1/p')
    printf '%s' "$RAW"
}

field_pack() {
    printf '%s' "$1" | tr '\n\r\t' '   ' | sed 's/|/@PIPE@/g'
}

field_unpack() {
    printf '%s' "$1" | sed 's/@PIPE@/|/g'
}

drop_last() {
    printf '%s' "$1" | sed 's/|[^|]*$//'
}

drop_first() {
    printf '%s' "$1" | sed 's/^[^|]*|//'
}

first_field() {
    printf '%s' "$1" | sed 's/|.*//'
}

count_rules() {
    wc -l < "$RULES_FILE" | tr -d ' '
}

count_enabled() {
    grep -c '|on|' "$RULES_FILE"
}

count_hits() {
    wc -l < "$HITS_FILE" | tr -d ' '
}

count_members() {
    wc -l < "$MEMBERS_FILE" | tr -d ' '
}

now_epoch() {
    date +%s
}

now_text() {
    date '+%Y-%m-%d %H:%M:%S'
}

action_rank() {
    case "$1" in
        record) printf '3' ;;
        remind) printf '2' ;;
        ignore) printf '1' ;;
        *) printf '0' ;;
    esac
}

final_limit() {
    LIMIT="$1"
    case "$LIMIT" in
        ''|*[!0-9]*) LIMIT="$CFG_LIMIT" ;;
    esac
    case "$LIMIT" in
        ''|*[!0-9]*) LIMIT=20 ;;
    esac
    printf '%s' "$LIMIT"
}

rule_name() {
    first_field "$1"
}

rule_pattern() {
    field_unpack "$(drop_last "$(drop_last "$(drop_last "$(drop_first "$1")")")")"
}

rule_action() {
    drop_last "$(drop_last "$(drop_first "$1")")" | sed 's/.*|//'
}

rule_enabled() {
    drop_last "$1" | sed 's/.*|//'
}

rule_created() {
    printf '%s' "$1" | sed 's/.*|//'
}

hit_time() {
    drop_first "$1" | sed 's/|.*//'
}

hit_rule() {
    drop_first "$(drop_first "$1")" | sed 's/|.*//'
}

hit_action() {
    drop_first "$(drop_first "$(drop_first "$1")")" | sed 's/|.*//'
}

hit_text() {
    field_unpack "$(drop_first "$(drop_first "$(drop_first "$(drop_first "$1")")")")"
}

member_time() {
    drop_first "$1" | sed 's/|.*//'
}

member_event() {
    drop_first "$(drop_first "$1")" | sed 's/|.*//'
}

member_name() {
    field_unpack "$(drop_first "$(drop_first "$(drop_first "$1")")")"
}

print_rule_line() {
    printf '%s\t模式 %s\t动作 %s\t状态 %s\t建立 %s\n' \
        "$(rule_name "$1")" "$(rule_pattern "$1")" "$(rule_action "$1")" \
        "$(rule_enabled "$1")" "$(rule_created "$1")"
}

print_hit_line() {
    printf '%s\t规则 %s\t动作 %s\t原文 %s\n' \
        "$(hit_time "$1")" "$(hit_rule "$1")" "$(hit_action "$1")" "$(hit_text "$1")"
}

print_member_line() {
    EVENT=$(member_event "$1")
    case "$EVENT" in
        join) LABEL="入群" ;;
        leave) LABEL="退群" ;;
        *) LABEL="$EVENT" ;;
    esac
    printf '%s\t%s\t%s\n' "$(member_time "$1")" "$LABEL" "$(member_name "$1")"
}

match_rule() {
    PATTERN=$(field_unpack "$1")
    case "$PATTERN" in
        re:*)
            printf '%s' "$2" | grep -qE "$(printf '%s' "$PATTERN" | sed 's/^re://')"
            ;;
        *)
            printf '%s' "$2" | grep -qF "$PATTERN"
            ;;
    esac
}

do_rules_list() {
    TOTAL=$(count_rules)
    printf '规则总数 %s 条，启用 %s 条\n' "$TOTAL" "$(count_enabled)"
    if [ "$TOTAL" -eq 0 ]; then
        printf '规则表为空，可用 group_admin_rules_add 新增\n'
        return 0
    fi
    while IFS= read -r LINE; do
        [ -n "$LINE" ] || continue
        print_rule_line "$LINE"
    done < "$RULES_FILE"
}

do_rules_add() {
    NAME=$(field_pack "$(arg_str name)")
    PATTERN=$(field_pack "$(arg_str pattern)")
    ACTION=$(arg_str action)
    [ -n "$NAME" ] || { printf '错误：缺少 name 参数\n'; exit 1; }
    [ -n "$PATTERN" ] || { printf '错误：缺少 pattern 参数\n'; exit 1; }
    [ -n "$ACTION" ] || ACTION="$CFG_ACTION"
    case "$ACTION" in
        remind|ignore|record) ;;
        *) printf '错误：action 只能是 remind、ignore、record\n'; exit 1 ;;
    esac
    if cut -d'|' -f1 "$RULES_FILE" | grep -qxF "$NAME"; then
        printf '错误：规则 %s 已存在，先 group_admin_rules_remove 再新增\n' "$(field_unpack "$NAME")"
        exit 1
    fi
    printf '%s|%s|%s|on|%s\n' "$NAME" "$PATTERN" "$ACTION" "$(now_text)" >> "$RULES_FILE"
    printf '已新增规则 %s\n模式 %s\n动作 %s\n规则总数 %s 条\n' \
        "$(field_unpack "$NAME")" "$(field_unpack "$PATTERN")" "$ACTION" "$(count_rules)"
}

do_rules_remove() {
    NAME=$(field_pack "$(arg_str name)")
    [ -n "$NAME" ] || { printf '错误：缺少 name 参数\n'; exit 1; }
    if ! cut -d'|' -f1 "$RULES_FILE" | grep -qxF "$NAME"; then
        printf '错误：没有名为 %s 的规则\n' "$(field_unpack "$NAME")"
        exit 1
    fi
    NEW_FILE="$RULES_FILE.new"
    : > "$NEW_FILE"
    while IFS= read -r LINE; do
        [ -n "$LINE" ] || continue
        [ "$(rule_name "$LINE")" = "$NAME" ] && continue
        printf '%s\n' "$LINE" >> "$NEW_FILE"
    done < "$RULES_FILE"
    mv -f "$NEW_FILE" "$RULES_FILE"
    printf '已删除规则 %s\n剩余规则 %s 条\n' "$(field_unpack "$NAME")" "$(count_rules)"
}

do_check() {
    TEXT=$(field_unpack "$(field_pack "$(arg_str text)")")
    [ -n "$TEXT" ] || { printf '错误：缺少 text 参数\n'; exit 1; }
    SUMMARY=$(printf '%s' "$TEXT" | cut -c1-120)
    HIT_COUNT=0
    BEST_ACTION="none"
    BEST_RANK=0
    LIST=""
    while IFS= read -r LINE; do
        [ -n "$LINE" ] || continue
        [ "$(rule_enabled "$LINE")" = "on" ] || continue
        R_PATTERN=$(rule_pattern "$LINE")
        [ -n "$R_PATTERN" ] || continue
        if match_rule "$R_PATTERN" "$TEXT"; then
            HIT_COUNT=$((HIT_COUNT + 1))
            R_NAME=$(rule_name "$LINE")
            R_ACTION=$(rule_action "$LINE")
            LIST="$LIST
命中规则 $(field_unpack "$R_NAME")，建议动作 $R_ACTION"
            RANK=$(action_rank "$R_ACTION")
            if [ "$RANK" -gt "$BEST_RANK" ]; then
                BEST_RANK="$RANK"
                BEST_ACTION="$R_ACTION"
            fi
            case "$R_ACTION" in
                remind|record)
                    printf '%s|%s|%s|%s|%s\n' "$(now_epoch)" "$(now_text)" \
                        "$R_NAME" "$R_ACTION" "$(field_pack "$SUMMARY")" >> "$HITS_FILE"
                    ;;
            esac
        fi
    done < "$RULES_FILE"
    printf '检查文本 %s\n' "$TEXT"
    printf '命中 %s 条规则\n' "$HIT_COUNT"
    if [ "$HIT_COUNT" -gt 0 ]; then
        printf '%s\n' "$LIST" | sed '/^$/d'
    fi
    printf '建议动作 %s\n' "$BEST_ACTION"
}

do_hits() {
    LIMIT=$(final_limit "$(arg_num limit)")
    TOTAL=$(count_hits)
    printf '命中记录共 %s 条，显示最近 %s 条\n' "$TOTAL" "$LIMIT"
    if [ "$TOTAL" -eq 0 ]; then
        printf '暂无记录\n'
        return 0
    fi
    tail -n "$LIMIT" "$HITS_FILE" | while IFS= read -r LINE; do
        [ -n "$LINE" ] || continue
        print_hit_line "$LINE"
    done
}

do_hits_clear() {
    BEFORE=$(count_hits)
    : > "$HITS_FILE"
    printf '已清空命中记录，共删除 %s 条\n' "$BEFORE"
}

do_members() {
    LIMIT=$(final_limit "$(arg_num limit)")
    TOTAL=$(count_members)
    printf '成员进出记录共 %s 条，显示最近 %s 条\n' "$TOTAL" "$LIMIT"
    if [ "$TOTAL" -eq 0 ]; then
        printf '暂无记录，可用 /群管 入群 成员名 或 /群管 退群 成员名 留痕\n'
        return 0
    fi
    tail -n "$LIMIT" "$MEMBERS_FILE" | while IFS= read -r LINE; do
        [ -n "$LINE" ] || continue
        print_member_line "$LINE"
    done
}

print_summary() {
    HITS=$(count_hits)
    printf '群管概况\n'
    printf '规则 %s 条，启用 %s 条\n' "$(count_rules)" "$(count_enabled)"
    printf '命中 %s 条\n' "$HITS"
    printf '成员留痕 %s 条\n' "$(count_members)"
    printf '最近 3 条命中\n'
    if [ "$HITS" -eq 0 ]; then
        printf '暂无\n'
        return 0
    fi
    tail -n 3 "$HITS_FILE" | while IFS= read -r LINE; do
        [ -n "$LINE" ] || continue
        print_hit_line "$LINE"
    done
}

append_member() {
    printf '%s|%s|%s|%s\n' "$(now_epoch)" "$(now_text)" "$1" \
        "$(field_pack "$2")" >> "$MEMBERS_FILE"
}

do_command() {
    FIRST="${1:-}"
    SECOND="${2:-}"
    case "$FIRST" in
        入群|join)
            if [ -z "$SECOND" ]; then
                printf '用法 /群管 入群 成员名\n'
                return 1
            fi
            append_member join "$SECOND"
            printf '已记录入群 %s\n' "$SECOND"
            return 0
            ;;
        退群|leave)
            if [ -z "$SECOND" ]; then
                printf '用法 /群管 退群 成员名\n'
                return 1
            fi
            append_member leave "$SECOND"
            printf '已记录退群 %s\n' "$SECOND"
            return 0
            ;;
        帮助|help)
            printf '用法 /群管\n'
            printf '用法 /群管 入群 成员名\n'
            printf '用法 /群管 退群 成员名\n'
            return 0
            ;;
    esac
    print_summary
}

ensure_data

if [ -n "$TOOL_NAME" ]; then
    case "$TOOL_NAME" in
        group_admin_rules_list) do_rules_list ;;
        group_admin_rules_add) do_rules_add ;;
        group_admin_rules_remove) do_rules_remove ;;
        group_admin_check) do_check ;;
        group_admin_hits) do_hits ;;
        group_admin_hits_clear) do_hits_clear ;;
        group_admin_members) do_members ;;
        *)
            printf '错误：未知工具 %s\n' "$TOOL_NAME"
            exit 1
            ;;
    esac
else
    if [ "$#" -eq 0 ] && [ -n "${BF_ARGS:-}" ]; then
        set -- $BF_ARGS
    fi
    do_command "${1:-}" "${2:-}"
fi