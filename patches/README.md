# iNiR 本地补丁

`inir update` 会覆盖 iNiR 自带的翻译与 niri 配置，这些补丁用于覆盖后一键重放。

| 脚本 | 作用 |
| --- | --- |
| `apply-inir-files-zh.sh` | 给 iNiR Files 装 626 条中文翻译（`share/inir-files/i18n/zh_CN.json`） |
| `apply-inir-zh.sh` | 修正 iNiR 壳自身的 37 条中文错译（`~/.config/quickshell/inir/translations/zh_CN.json`） |
| `apply-inir-mod-e.sh` | `Mod+E` 打开 iNiR Files 而不是 nautilus（`~/.config/niri/config.d/70-binds.kdl`） |

打完补丁后：翻译需要 `inir stop && inir start`；键位 niri 会自动热重载。
