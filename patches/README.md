# patches/ —— `inir update` 之后需要重放的补丁

iNiR 的 `inir update` 会覆盖 `~/.config/quickshell/inir/translations/`、
`~/.local/share/inir/plugins/*/translations/`、`~/.config/niri/config.d/70-binds.kdl`
以及 `~/.local/share/inir/files/current/share/inir-files/i18n/`。升级后按需重跑：

| 脚本 | 作用 | 目标文件 |
| --- | --- | --- |
| `apply-inir-zh.sh` | iNiR 中文翻译修正（翻译共 6 条，全在 ii 字典）| shell `translations/zh_CN.json` + 4 个 `plugins/*/translations/zh_CN.json`（插件优先级更高，必须一起打）|
| `apply-inir-lock-fingerprint.sh` | 锁屏指纹探测重试（开机时 fprintd 未就绪导致指纹按钮整场消失）| `~/.config/quickshell/inir/modules/shared/lock/LockContext.qml` |
| `apply-inir-lock-pam-password.sh` | 锁屏"密码"框走纯密码 PAM 服务，不被 with-fingerprint 截胡 | `~/.config/quickshell/inir/modules/shared/lock/LockContext.qml` + `/etc/pam.d/inir-lock` |
| `apply-inir-lock-resume-fingerprint.sh` | 指纹 30 秒超时不再永久禁用；唤醒后重新探测指纹 | `~/.config/quickshell/inir/modules/shared/lock/LockContext.qml` + `Lock.qml` |
| `apply-inir-mod-e.sh` | 把 Mod+E 从 nautilus 改成 iNiR Files | `~/.config/niri/config.d/70-binds.kdl`（改完自动 `niri validate`）|
| ~~`apply-inir-files-zh.sh`~~ | **已停用**：上游 0.2.7 起自带中文且更准，重跑会覆盖回去。仅留档 | ~~`i18n/zh_CN.json`~~ |

打完后 `inir restart` 生效。所有补丁都是幂等的，重复跑只会补差异。

统计（2026-12-24）：**翻译补丁 6 条** + **QML 补丁 3 条**（`LockContext.qml` 2 条、
`Lock.qml` 1 条）+ 键位补丁 1 条。

`apply-inir-lock-resume-fingerprint.sh` 的来由（2026-12-24 复现确认）：
`/etc/pam.d/inir-fprintd` 的 `pam_fprintd.so` 没传 `timeout=`，默认 30 秒。
锁屏后 30 秒内没按传感器，`pam_authenticate()` 就返回 6 = `PAM_PERM_DENIED`
（实测 helper 打印 "Verification timed out" 后整 30 秒返回）。qs-rs 把它映射成
`PamResult.Error(2)`，`LockContext.qml` 的 `fingerPam.onCompleted` 直接把 Error
当永久失败 → `disableFingerprint()` 置 `fingerprintUnavailable = true`。只有
`startFingerprintSession()` 会复位它，而它只在 `screenLocked` false→true 边沿
调用；锁屏横跨整段睡眠，边沿从未出现 → 指纹整场消失，唤醒也不回来。

该脚本改两处：
1. `LockContext.qml`：`PamResult.Error` 不再立即永久禁用，改为计入
   `fingerprintFailures`（6 次才禁用），30 秒超时变成可重试。
2. `Lock.qml`：`focus()`（after-resume）里如果 `fingerprintUnavailable` 为真，
   先 `startFingerprintSession()` 重新探测，再走原来的 `reset()`。

## 中文补丁的分文件结构（2026-12-15 起）

以前是"一份 `inir-zh_CN.fixes.json` 打到所有 zh_CN.json"，会把 shell 的修正灌进插件字典。
现在按字典分开：

```
zh/shell.json    → ~/.config/quickshell/inir/translations/zh_CN.json        0 条（上游已全部修好）
zh/ii.json       → plugins/ii/translations/zh_CN.json      (Material)       6 条
zh/iris.json     → plugins/iris/translations/zh_CN.json    (iRiS)           0 条
zh/waffle.json   → plugins/waffle/translations/zh_CN.json  (Waffle)         0 条
zh/nihil.json    → plugins/nihil/translations/zh_CN.json   (NiHiL)          0 条
```

`inir-zh_CN.fixes.json`（旧的 147 条）已并入 `zh/shell.json`，仅作存档。
2026-12-22：`zh/shell.json` 归一化了 50 条转义键（`\\n` → 真换行），并修正 15 条译错；
插件补丁修正 18 条；`inir-files-zh_CN.json` 修正 5 条但脚本已停用。
2026-12-23：上游 a2d35321 合并了 #407/#91 的修复，补丁瘦身为 6 条（全在 ii）；
其余条目上游已改好，保留只会回退。
`zh/shell.json` 里那 147 条是**用户自己的决定**，以后加新修正时不要覆盖它们。

## 翻译审校约定

- 品牌/专名保留拉丁原文：iNiR、iRiS、Waffle、NiHiL、Material、Prism、Glyph、Jay、Hub、SDDM、Quickshell、qs-rs、Wayland、Xwayland、Niri、Umbriel、Cava、Vulkan、OpenGL、EasyEffects、Gowall、Konachan、Polkit、Mission Center、Studio、Shelf、Escalonado、illogical-impulse、end-4
- 人称一律"你"，不用"您"
- 术语：Overview=概览、scrim=遮罩、pill=胶囊、Profile（电源语境）=电源方案、upscale=超分、Dock=程序坞、Shelf=搁架、Workspace=工作区、Trackpoint=指点杆、keyring=密钥环、vignette=晕影
- 占位符 `%1 %2 %3` 的个数与顺序必须和原文一致（`apply-inir-zh.sh` 不校验这点，改完自己跑一遍）