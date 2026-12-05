# patches/ —— `inir update` 之后需要重放的补丁

iNiR 的 `inir update` 会覆盖 `~/.config/quickshell/inir/translations/`、
`~/.local/share/inir/plugins/*/translations/`、`~/.config/niri/config.d/70-binds.kdl`
以及 `~/.local/share/inir/files/current/share/inir-files/i18n/`。升级后按需重跑：

| 脚本 | 作用 | 目标文件 |
| --- | --- | --- |
| `apply-inir-zh.sh` | iNiR 中文翻译修正（147 条，含电池页与 172 条漏翻）| shell `translations/zh_CN.json` + 4 个 `plugins/*/translations/zh_CN.json`（插件优先级更高，必须一起打）|
| `apply-inir-mod-e.sh` | 把 Mod+E 从 nautilus 改成 iNiR Files | `~/.config/niri/config.d/70-binds.kdl`（改完自动 `niri validate`）|
| `apply-inir-files-zh.sh` | 给 iNiR Files 补中文（626 条，上游只有西班牙语）| `~/.local/share/inir/files/current/share/inir-files/i18n/zh_CN.json` |

打完后 `inir restart` 生效。补丁是幂等的，重复跑只会补差异。
