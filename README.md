# 群管

BotForge 扩展包，为 QQ 群维护一份可查询的群规则表，对消息文本做命中检查，并把命中与成员进出留痕到本机文件。

## 能力边界

**受 QQ 官方接口限制，本插件不能禁言或踢人，只做规则登记、命中检查与留痕。**

QQ 官方机器人 v2 群接口对外只提供两类调用：`POST /v2/groups/{group_openid}/messages` 与
`POST /v2/groups/{group_openid}/files`。禁言（`PATCH /guilds/{guild_id}/mute`）与踢人等接口
属于频道（guild）体系，不适用于 QQ 群。因此本插件不会、也无法对任何群成员执行处置动作。

命中规则后，插件只输出结论与建议动作（提醒、忽略、记名），真正的提醒文案由模型决定是否发到群里。
带 `remind` 或 `record` 动作的命中会写入本地记录，供事后查询。

## 安装

方式一：在 BotForge 的「插件市场」里点本仓库条目，按提示下载安装。

方式二：克隆后本地打包再导入。

```bash
git clone https://github.com/a2006-dev/BotForge-Plugin-DaFeiYu-TTS.git
cd BotForge-Plugin-DaFeiYu-TTS
bash build.sh
```

生成的 `dist/group-admin-1.0.0.bfpack` 可在 BotForge 扩展中心导入。

## 配置

| 配置项 | 默认值 | 说明 |
| --- | --- | --- |
| `HIT_LIMIT` | `20` | 查看命中记录与成员记录时默认显示的条数 |
| `DEFAULT_ACTION` | `remind` | 新增规则未指定动作时采用的处置动作，可选 `remind`、`ignore`、`record` |

配置值保存在本机，运行时以 `BF_CFG_HIT_LIMIT`、`BF_CFG_DEFAULT_ACTION` 注入脚本。

## 工具

| 工具 | 权限 | 说明 |
| --- | --- | --- |
| `group_admin_rules_list` | 允许 | 列出全部规则，含模式、处置动作与启用状态 |
| `group_admin_rules_add` | 需确认 | 新增规则，参数 `name`、`pattern`、`action` |
| `group_admin_rules_remove` | 需确认 | 按 `name` 删除规则 |
| `group_admin_check` | 允许 | 检查一段文本，返回命中规则与建议动作 |
| `group_admin_hits` | 允许 | 查看命中记录，参数 `limit` 可选 |
| `group_admin_hits_clear` | 需确认 | 清空命中记录 |
| `group_admin_members` | 允许 | 查看本机记录的成员进出，参数 `limit` 可选 |

### 规则模式

`pattern` 以 `re:` 开头时按扩展正则匹配，否则按普通子串匹配。

示例：`re:^\s*(加群|拉群)` 命中以「加群」或「拉群」开头的消息；`微信` 命中任何包含该词的文本。

### 处置动作

| 动作 | 含义 | 是否写入命中记录 |
| --- | --- | --- |
| `ignore` | 仅提示命中，不建议处理 | 否 |
| `remind` | 建议发提醒文案 | 是 |
| `record` | 建议记名留痕 | 是 |

一条文本命中多条规则时，`group_admin_check` 返回所有命中规则，建议动作取等级最高的一项
（`record` 高于 `remind`，`remind` 高于 `ignore`）。

## 指令

| 指令 | 用法 | 说明 |
| --- | --- | --- |
| `/群管` | `/群管` | 打印规则数、命中数、成员留痕数与最近 3 条命中 |
| `/群管` | `/群管 入群 成员名` | 记一条成员入群留痕 |
| `/群管` | `/群管 退群 成员名` | 记一条成员退群留痕 |
| `/groupadmin` | `/groupadmin` | 同 `/群管` |
| `/groupadmin` | `/groupadmin join 成员名` | 同 `/群管 入群` |
| `/groupadmin` | `/groupadmin leave 成员名` | 同 `/群管 退群` |

两条指令同时支持私聊与群聊。

## 数据文件

全部数据是插件目录 `data/` 下的纯文本，字段以 `|` 分隔，不依赖数据库与额外二进制。

| 文件 | 字段 |
| --- | --- |
| `data/rules.tsv` | 规则名 `|` 模式 `|` 动作 `|` 启用状态 `|` 建立时间 |
| `data/hits.tsv` | 时间戳 `|` 时间 `|` 规则名 `|` 动作 `|` 原文摘要 |
| `data/members.tsv` | 时间戳 `|` 时间 `|` 事件 `|` 成员 |

写入前自动 `mkdir -p data`。删除 `data/` 目录等同于恢复初始状态；插件重新运行时会自动重建空文件。

## 依赖

无外部依赖。脚本以 `/system/bin/sh` 执行，只用系统自带的 `sed`、`grep`、`date`、`wc`、`tail`、`cut`。

## 许可

MIT。
