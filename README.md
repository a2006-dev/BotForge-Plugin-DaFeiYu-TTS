# 大肥鱼 TTS

BotForge 扩展包，把文字合成为大肥鱼音色的语音。

## 安装

方式一：在 BotForge 的「插件市场」里点本仓库条目，按提示下载安装。

方式二：克隆后用 `bfpack` 目录自行打包导入。

```bash
git clone https://github.com/a2006-dev/BotForge-Plugin-DaFeiYu-TTS.git
cd BotForge-Plugin-DaFeiYu-TTS
bash build.sh
```

生成的 `dist/dafeiyu-tts-1.0.0.bfpack` 可在 BotForge 扩展中心导入。

## 配置

安装后在扩展详情页填写：

| 配置项 | 说明 |
| --- | --- |
| `API_KEY` | 大肥鱼 TTS 的密钥，在 https://licoai.tech 控制台兑换后复制 |
| `VOICE` | 音色 ID，留空用 `fish-luoli-mengmei` |

密钥只存在本机，运行时以 `BF_CFG_API_KEY` 注入脚本。

## 工具

| 工具 | 权限 | 说明 |
| --- | --- | --- |
| `tts_speak` | 需确认 | 合成一段文字，返回 WAV 绝对路径 |
| `tts_voices` | 允许 | 列出可用音色 |
| `tts_usage` | 允许 | 查询本周用量 |

`tts_speak` 只生成文件；把语音发到会话需要模型再调用内置的 `send_to_user`。
生成的文件放在扩展目录的 `out/` 下，脚本不会自动清理。

## 依赖

`curl` 或 `python3`，有其一即可。都没有时工具返回明确错误，不会静默失败。

## 接口

```text
POST https://tts.licoai.tech/tts-api/v1/speech
Authorization: Bearer <API Key>
{"text": "...", "voice": "...", "format": "wav"}
```

成功返回 WAV 二进制（`RIFF`/`WAVE`）。错误码：401 密钥无效、403 密钥不可用、
402 额度用完、429 频率限制。

## 许可

MIT。音色与合成服务由大肥鱼 TTS 提供，使用需遵守其服务条款。
