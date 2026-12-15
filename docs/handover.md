# niri + iNiR 桌面说明（2026-12-05 交接）

> 本机从「niri + waybar/mako」→「niri + Clavis(Qt/QML)」→ 现在用 **iNiR**（snowarch/iNiR 3.2.0，family = **iRiS**）。
> 旧配置全部在 `~/backups/niri-full-backup-20261205-2251.tar.gz`（含 waybar / mako / fuzzel / kitty / quickshell(Clavis) / niri 旧 377 行 config.kdl）。

---

## 1. 现在是谁在画桌面

| 组件 | 版本 / 路径 | 说明 |
| --- | --- | --- |
| niri | 26.04（Fedora 官方） | 合成器；配置见下节 |
| iNiR | 3.2.0（`inir version`） | 桌面壳，命令行 `inir`（`~/.local/bin/inir`，**不在默认 PATH**，脚本里用 `export PATH="$HOME/.local/bin:$PATH"`） |
| iNiR 运行时 | `/run/user/1000/inir/bin/inir-shell` | qs-rs（Rust 版 Quickshell，自带 Qt） |
| 壁纸后端 | awww（`awww-daemon` 图层） | 分数缩放也能铺满，这是换 iNiR 的主要收益之一 |
| 主题 | Catppuccin Mocha | `appearance.theme = "catppuccin-mocha"` |

- 配置目录：`~/.config/inir/config.json`（≈91 KB 的 JSON，所有外观/行为都在这里，也可用设置界面改）
- niri 配置被 iNiR 接管：`~/.config/niri/config.kdl`（入口）+ `~/.config/niri/config.d/{10-input-and-cursor,20-layout-and-overview,30-window-rules,40-environment,50-startup,60-animations,70-binds,80-layer-rules,90-user-extra}.kdl`
  - **自己的改动只写 `90-user-extra.kdl`**，否则 `inir update` 会覆盖。

## 2. 常用命令

```bash
export PATH="$HOME/.local/bin:$PATH"
export WAYLAND_DISPLAY=wayland-1 XDG_RUNTIME_DIR=/run/user/1000   # 在 niri 会话外敲 inir 时必须

inir start / stop          # 起停壳（stop 会把内存里的 panelFamily 写回 config.json）
inir status                # 版本、运行时路径、仓库路径
inir settings              # 打开设置窗口（也可 Super+,）
inir doctor / inir logs    # 排错
inir update                # 升级（下载预编译 parts）
inir panel-family set iris # 切 family：material / iris / waffle / nihil（Super+Shift+W 也能切）
```

IPC：`inir ipc <target> <function>`，常用 target：`bar`、`settings`、`overview`、`session`、`clipboard`、`wallpaperLauncher`、`wallpaperSelector`、`panelFamily`。

## 3. 我改过什么（相对 iNiR 默认）

| 键 | 值 | 原因 |
| --- | --- | --- |
| `panelFamily` | `iris` | 选中 iRiS 外观 |
| `welcomeWizard.completed` / `skipped` | `true` | 跳过首次向导 |
| `appearance.theme` | `catppuccin-mocha` | 默认 `auto` 会按壁纸亮度乱切，导致 DSH 变浅色 |
| `appearance.wallpaperTheming.terminalGenerationProps.forceDarkMode` | `true` | 终端配色永远走暗色 |
| `time.format` | `HH:mm` | 默认 `hh:mm`（12 小时制）显示错乱 |
| `idle.lockTimeout` / `idle.onBattery.lockTimeout` | `0` | **关闭自动锁屏**：本机 PAM 先等指纹约 40 秒才轮到密码，无人值守极易锁死（曾用 ydotool 才救回来） |

另外全局：`gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'`。

## 4. 必应壁纸（默认已关掉每日自动）

- 脚本：`~/.local/bin/bing-wallpaper.sh`
  - 数据源 `https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=zh-CN`
  - 下载 `${urlbase}_UHD.jpg`（失败退 `_1920x1080.jpg`）→ `~/Pictures/Wallpapers/bing/bing-<startdate>.jpg`，并写同名 `.txt`（标题 + 版权）
  - 只保留最近 14 张（`BING_WALLPAPER_KEEP`）
  - 应用方式：`~/.config/quickshell/inir/scripts/colors/switchwall.sh --image <图> --mode dark`（换壁纸 + 重算配色 + 写 config）
  - 日志：`~/.local/state/bing-wallpaper.log`；`--no-apply` 只下载不换；`--idx N` 取 N 天前
- 开关：`~/.local/bin/bing-wallpaper-daily.sh`（**当前状态：关**）
  ```bash
  bing-wallpaper-daily.sh status        # 看开/关
  bing-wallpaper-daily.sh on            # 打开每日自动
  bing-wallpaper-daily.sh off           # 关掉每日自动（默认就是这个）
  bing-wallpaper-daily.sh toggle        # 一键切换
  bing-wallpaper-daily.sh now           # 立刻换一张，不改开关
  bing-wallpaper-daily.sh at 08:30      # 改成每天 08:30 并打开
  ```
  - 启动器里也有入口：`必应壁纸：切换每日自动`（`~/.local/share/applications/bing-daily-toggle.desktop`，点一下切一次并弹通知）
  - 2026-12-14 按要求取消每日自动。定时器已 `disable`，壁纸停在 `bing-20261213.jpg` 不再变。
- 定时器本体：`bing-wallpaper.timer`（`OnCalendar=*-*-* 07:00` + `OnStartupSec=2min`），只在开关为「开」时才生效
  ```bash
  systemctl --user list-timers bing-wallpaper.timer
  systemctl --user start bing-wallpaper.service   # 立刻手动跑一次
  journalctl --user -u bing-wallpaper.service -n 30
  ```
- iNiR 侧配置：`background.wallpaperPath` 指向当前那张；想让它按目录自动轮换，可把 `background.autoWallpaper.enable = true`、`folder` 设为 `~/Pictures/Wallpapers/bing`。

## 5. 键位（iNiR/iRiS 自带）

| 快捷键 | 作用 |
| --- | --- |
| Super | 打开概览 |
| Super + D | Spotlight 搜索 |
| Super + A | 浮动 / 平铺切换 |
| Super + Q | 关闭窗口 |
| Super + F | 全屏 |
| Super + , | iNiR 设置 |
| Super + Shift + W | 切换 family（material / iris / waffle / nihil） |
| Super + 1..9 / 方向键 | niri 原生工作区与焦点（见 config.d/70-binds.kdl） |

## 6. 回退 / 换回

```bash
# 回到 Clavis 壳（还装着）
systemctl --user disable --now clavis-shell.service   # 如果之前启用了
inir stop
systemctl --user enable --now clavis-shell.service

# 完全回到 waybar/mako（旧配置）
tar -xzf ~/backups/niri-full-backup-20261205-2251.tar.gz -C ~
```
> 注意：iNiR 会重写 `~/.config/niri/config.kdl`，所以解包前先把它挪走。

## 7. 已知问题

- 顶栏时钟曾显示 `25:10` 这类怪值；把 `time.format` 从 `hh:mm` 改成 `HH:mm` 后基本正常，但仍比系统时间快十几分钟（iNiR 自身 bug，可在 设置 › 顶部栏 › 时钟 里换样式验证）。
- iNiR 的 niri 配置**没有命名工作区**，开机后所有窗口都在同一个滚动工作区里；要恢复 1..6 固定工作区，在 `90-user-extra.kdl` 里加 `workspace "1"` … `workspace "6"`。
- 首次装完要求**重启电脑**（新用户组 video/i2c/input 只在重新登录时生效）；未重启时个别功能可能缺权限。
- 缺 ddcutil（外接屏亮度）、rclone 等可选依赖，`inir doctor` 会提示，不影响主流程。

---

## 8. 登录界面：SDDM + iNiR 的 ii-pixel（2026-12-06 配置）

登录界面用的是 **SDDM**（不是 GDM），主题是 iNiR 自带的 **ii-pixel**，greeter 本身跑在 **niri Wayland** 上。

| 文件 | 内容 |
|---|---|
| `/etc/sddm.conf.d/99-inir-theme.conf` | `[Theme] Current=ii-pixel` |
| `/etc/sddm.conf.d/98-inir-greeter.conf` | `[General] DisplayServer=wayland` + `[Wayland] CompositorCommand=/usr/bin/niri -c /usr/share/inir/sddm/niri-greeter.kdl` |
| `/usr/share/sddm/themes/ii-pixel/` | 主题本体（LoginCover / LoginFrame / LoginLens / ClassicLogin / WaffleLogin / LoginCore） |
| `/var/lib/sddm/state.conf` | 预置 `User=$USER`、`Session=niri.desktop` → 登录默认选你、默认进 niri |
| 服务 | `sddm` enabled，`gdm` disabled，`display-manager.service → sddm.service` |

- 设置页：iNiR 设置 › 锁屏与登录 › 登录 —— **登录样式**（封面 / 框架 / 透镜）、**登录界面**（自动 / iRiS / Waffle / 经典），配色随壁纸自动同步。
- 重装/更新主题：`cd ~/Projects/inir && INIR_SDDM_AUTO_APPLY=yes INIR_SDDM_ENABLE_SERVICE=yes INIR_SDDM_GREETER=niri ./scripts/sddm/install-pixel-sddm.sh`
- 预览（不动当前会话）：`sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/ii-pixel`
- **回退到 GDM**：TTY（`Ctrl+Alt+F3`）登录后
  ```bash
  sudo systemctl disable --now sddm
  sudo systemctl enable --force gdm
  sudo reboot
  ```

## 9. Fedora 大版本升级清单（44 → 45）

> 📌 同一份清单另存了一份**能在 TTY 里读的纯文本**：`~/backups/UPGRADE-44-to-45.md`
> （上半部分全 ASCII 命令——TTY 控制台字体通常没有中文，中文会变方块；下半部分是解释）。
> 本文件也复制到了 `~/backups/niri-inir-README.md`。升级翻车时 `cat ~/backups/UPGRADE-44-to-45.md` 即可。

```bash
# ① 升级前
inir stop
tar -czf ~/backups/pre-upgrade-$(date +%F).tar.gz \
    ~/.config/{niri,inir,quickshell} ~/.local/bin/bing-wallpaper.sh \
    ~/.config/systemd/user/{inir.service,bing-wallpaper.service,bing-wallpaper.timer}
sudo dnf upgrade --refresh
sudo dnf system-upgrade download --releasever=45 --allowerasing
sudo dnf system-upgrade reboot
```

```bash
# ② 升级后
niri validate -c ~/.config/niri/config.kdl     # KDL 语法/action 名每年都可能变
inir doctor                                    # 看缺什么
inir update                                    # 更新 iNiR 本体 + 预编译 parts
cd ~/Projects/inir && INIR_SDDM_AUTO_APPLY=yes INIR_SDDM_ENABLE_SERVICE=yes \
    INIR_SDDM_GREETER=niri ./scripts/sddm/install-pixel-sddm.sh
systemctl --user daemon-reload
inir logs                                      # 起不来时先看日志
```

注意：
- niri 的动作名/KDL 语法在大版本间会删改（25.05→26.04 就删了 `toggle-touchpad`、`move-column-to-new-workspace-below/above`），升级后**必须**跑一次 `niri validate`。
- Fedora 官方只测试 Workstation(GNOME) 升级路径；niri + 第三方壳第一天出问题的概率高于 GNOME，请留时间排错。
- 保留 GNOME 的实际价值：升级翻车时还有 `gdm` + `gnome-shell` 这个完整备用桌面可以进（`rpm -q --whatrequires gnome-shell` 里就有 `gdm`，所以卸 GNOME 会连带卸 GDM）。

## 10. 不在 rpm 里的部件（升级后可能需要重建）

| 部件 | 位置 | 怎么装的 | 坏了的表现 | 修复 |
|---|---|---|---|---|
| **M3Shapes**（QML 插件） | `/usr/lib64/qt6/qml/M3Shapes` | cmake 装到 `/usr`（非 rpm） | 启动报 `module "M3Shapes" is not installed` | `cd ~/Projects/m3shapes && cmake -B build -DCMAKE_INSTALL_PREFIX=/usr && ninja -C build && sudo cmake --install build` |
| **libcava.so** | `/usr/local/lib64/libcava.so`、`/usr/local/include/cava/`、`/usr/local/lib64/pkgconfig/libcava.pc` | 用 **g++** 从 cava 的 `cavalib` 分支编（gcc 会导出 C 符号，必须 C++） | 报 `undefined symbol: _Z9cava_initijiidii` | 重编 + `sudo ldconfig` |
| **key-cli** | `/usr/local/lib/key-cli/venv`、`/usr/local/bin/key`、`/usr/local/bin/key-sysmon` | `pip wheel` + venv 手工部署 | `key version` 报错；CapsLock 通知/录音/IPC 失效 | 重建 venv 重新部署（Python 大版本跳会直接废掉 venv） |
| ii-pixel SDDM 主题 | `/usr/share/sddm/themes/ii-pixel`、`/etc/sddm.conf.d/9{8,9}-inir-*.conf`、`/usr/share/inir/sddm/niri-greeter.kdl` | iNiR 脚本（非 rpm） | 登录界面变回默认样式或黑屏 | 重跑 `install-pixel-sddm.sh` |
| iNiR 本体 | `~/.config/quickshell/inir`、`~/.local/bin/inir`、`~/.local/share/inir` | `./setup install` | 壳起不来 | `inir update`；必要时重跑 `./setup install` |
| 必应壁纸脚本 | `~/.local/bin/bing-wallpaper.sh` + `~/.config/systemd/user/bing-wallpaper.{service,timer}` | 自写 | 不再自动换壁纸 | `systemctl --user daemon-reload && systemctl --user restart bing-wallpaper.timer` |
| quickshell + Clavis（**已停用**） | `/usr/local/bin/{quickshell,qs}`、`/usr/local/lib64/qt6/qml/Clavis` | 源码 cmake 装到 `/usr/local` | —— | 可直接删掉 |

**rpm 管、升级不用管**：niri、awww（0.12.1，壁纸后端）、sddm、qt6 全家、iNiR 依赖的 KDE 主题框架（plasma-integration / kf6-frameworkintegration / breeze-gtk / kvantum / kde-cli-tools / kdialog）、PAM/polkit/gnome-keyring。

## 11. 文件管理器：iNiR Files 是**独立**的（不依赖 GNOME / Nautilus）

- 启动器：`~/.local/bin/inir-files` → `~/.local/share/inir/files/current/bin/inir-files`（bash）
  → 用 **qs-rs**（iNiR 自带的 Quickshell 运行时）跑 QML 界面，后端是 `libexec/inir-files-core`（Rust，8 MB ELF），**完全没有 GTK / Nautilus 依赖**。
- 自带能力：Miller 列（Ctrl+3）、照片画廊（Ctrl+4）、命令面板（Ctrl+K）、磁盘占用透镜（Ctrl+Shift+U）、Markdown/代码/PDF/音视频预览、EXIF/HDR 元数据、**内置 LocalSend v2.1 局域网互传**（就是截图里那个弹窗）、以管理员打开（pkexec）、原生 XDG portal 文件选择器。
- 向 D-Bus 提供 `org.freedesktop.FileManager1`（应用的"在文件夹中显示"）与 `org.freedesktop.impl.portal.FileChooser`。
- 与 iNiR 的关系：监听 iNiR 生成的 `app-palette.json` / `app-look.json` / `theme-meta.json` 实时同步配色、字体、圆角、缩放；**没有 iNiR 时回退到中性 graphite 配色**，单独也能跑。
- 结论：**卸掉 GNOME 不影响它**。Nautilus 只是"想用 GNOME 原生文件管理器"时才需要（现在 `nautilus` 还装着，默认文件管理器仍是 Nautilus，iNiR Files 没去抢）。
## 12. 配置已经进 git（2026-12-06 起）

- 仓库：**https://github.com/flykhan/niri-dotfiles**（**PUBLIC**）。已公开前脱敏：`hotspot.password`、`weather.city` 清空，`$HOME` 换成 `__HOME__` 占位符（`tools/scrub-home.py` 写入、`restore.sh` 恢复时展开），全历史也用 `git filter-repo` 重写过；旧的私有库已删除。
- 本地路径：`~/Projects/dotfiles-niri`
- 结构：`files/` = `$HOME` 镜像；`gnome/` = 应用抽屉 dconf 导出；`docs/` = 本文档 + 升级速查；`tools/` = 存档/恢复脚本

```bash
cd ~/Projects/dotfiles-niri

# 改完东西，一条命令存档并推送（没有变化不会产生空提交）
./tools/save.sh "调了顶栏时钟格式"

# 看历史 / 对比 / 回滚
git log --oneline
git diff HEAD~1 -- files/.config/niri/config.d/70-binds.kdl
git checkout HEAD~1 -- files/.config/inir/config.json && ./tools/restore.sh --only .config/inir

# 恢复（先自动备份现有配置到 ~/backups/dotfiles-restore-<时间>/）
./tools/restore.sh --dry-run     # 先看会覆盖什么
./tools/restore.sh               # 全量恢复
```

- **每日自动存档**：`systemctl --user status dotfiles-autosave.timer`（23:40 提交+推送，无变化则跳过）。
  关掉：`systemctl --user disable --now dotfiles-autosave.timer`
- 提交签名被关掉了（`git config commit.gpgsign false`）——因为 GPG 走 pinentry，在 systemd timer 里没有 tty 会失败。
- ⚠️ `docs/bashrc.reference` 里的 `ANTHROPIC_API_KEY` 已打码；原 `~/.bashrc` 里是明文，建议换一个 key。

## 13. 已移除：早期的 waybar/mako 与 Clavis 那一套（2026-12-06）

用户明确说"最开始 waybar、参考 statindet/quickshell 那一套不要了"，已清理：

| 位置 | 内容 | 处置 |
|---|---|---|
| `/usr/local/bin/quickshell` + `qs` | Clavis 用的 quickshell 0.3.2（225 MB） | 已删除 |
| `/etc/xdg/quickshell/clavis` | Clavis 壳配置 | 已删除 |
| `/usr/lib64/qt6/qml/Clavis` | Clavis 原生 QML 插件 | 已删除 |
| `/usr/lib/systemd/user/clavis-shell.service` | Clavis 用户服务单元 | 已删除 |
| `~/.config/waybar`、`~/.config/mako` | 最早的顶栏/通知配置 | 移到 `~/backups/removed-20261206/` |
| 仓库 `files/.config/{waybar,mako}` | 同上 | `git rm`，历史仍可追（`git show fd0d7b4`） |

**保留**（iNiR 依赖，别删）：`/usr/lib64/qt6/qml/M3Shapes`、`/usr/local/lib64/libcava.so`、`/usr/local/lib/key-cli/venv` + `/usr/local/bin/key`。
源码检出还在：`~/Projects/quickshell-src`（2.9 GB）、`~/Projects/quickshell-clavis`（346 MB）——要腾空间可以删，删了不影响运行（Clavis 已不再使用）。

## 14. 2026-12-15：升级到 iNiR 3.2.1 + 重做中文/指纹补丁

- 版本：`3.2.0` → **`3.2.1`**（commit `b0f97e4d`，stable）。快照 `20261215-115156-605614646-6f808a1`，翻车用 `inir rollback`。
- 新增依赖：**gpu-screen-recorder 6.2.1**（源码编译，装到 `/usr/local/bin`），替换了 wf-recorder。
- 偏好变化：通知/会话音效默认**关闭**，默认音效包改为 **Orbit**（自定义的保留）。

### 补丁（`~/Projects/dotfiles-niri/patches/`，`inir update` 后会丢，重跑即可）

| 脚本 | 作用 |
|---|---|
| `apply-inir-zh.sh` | 中文翻译，按字典分文件：`zh/shell.json`(269) / `ii`(150) / `iris`(23) / `waffle`(54) / `nihil`(6) |
| `apply-inir-lock-fingerprint.sh` | **新增**：锁屏指纹探测重试（开机 fprintd 未就绪导致指纹按钮整场消失）|
| `apply-inir-files-zh.sh` | iNiR Files 中文 644 条 + `I18n.qml` 语言白名单 |
| `apply-inir-mod-e.sh` | Mod+E → iNiR Files |

一键：`cd ~/Projects/dotfiles-niri/patches && ./apply-inir-zh.sh && ./apply-inir-lock-fingerprint.sh && ./apply-inir-files-zh.sh && ./apply-inir-mod-e.sh && inir restart`

### `inir doctor` 唯一失败项

`✗ Qt theming — Darkly Qt style not installed`：Fedora 仓库没有这个包，得从
<https://github.com/AlessioC31/darkly> 源码编译。只影响"Qt 应用是否跟随 Material You 配色"，
不影响外壳。另：`Readex Pro` 字体可选缺失。

### 小坑

`/opt/devecostudio/sdk/default/openharmony/toolchains/diff` 在 PATH 里顶掉了系统 `diff`，
连 `diff -u` 都不支持。脚本里用 `/usr/bin/diff`。

## 15. 2026-12-15：锁屏"密码解不开"事故（authselect 指纹截胡 + kmscon 抢 DRM）

现象：锁屏敲正确密码毫无反应。`journalctl --user` 里刷：

```
WARN qml: [LockContext] PAM timeout - aborting conversation
pam: error while authenticating: Permission denied
PAM _pam_init_handlers: no default config other
```

一次事故三个根因，互不相干：

| # | 根因 | 证据 | 处理 |
|---|---|---|---|
| 1 | authselect 开了 **with-fingerprint** → `/etc/authselect/system-auth:8` 有 `auth sufficient pam_fprintd.so`；锁屏密码 `PamContext` 没写 config，Quickshell 缺省用 PAM 服务 **`login`** → `/etc/pam.d/login` include system-auth → 敲密码时 PAM 先去等指纹，iNiR 的 `pamTimeoutTimer`(10s) 先到期 | `qs --qs-pam-helper /etc/pam.d login $USER` 回的是 `Place your finger…` 而不是 `Password:` | `sudo authselect disable-feature with-fingerprint`（现 features：with-silent-lastlog、with-mdns4） |
| 2 | 屏幕其实停在 **tty3 的 kmscon**，且 kmscon 长期握着 DRM master → niri `Page flip commit failed … Permission denied (os error 13)` → 黑屏 | `/sys/kernel/debug/dri/1/clients`：`kmscon master=y`，niri 不在列表 | 应急 `sudo loginctl activate <session-id>` 切回 niri 的 VT；kmscon（tty3/4/5/6，8月30日 enable）用户决定暂不动 |
| 3 | 指纹报 `Authorization denied … Claim … Device was already claimed`：锁屏 750ms 重试循环 + 卡死的 helper 反复抢设备；且 fprintd 的 polkit `verify` 是 `allow_inactive=no`，**会话不活跃时必然 Permission denied** | `journalctl -u fprintd` | 卡死 helper 掉线后自愈；`fprintd-verify $USER` 能正常 `Verify started!`。3 枚指纹在（Synaptics），锁屏活跃时才可用 |

顺带确认：`/etc/pam.d/sddm` 在 12-13 被加过 `pam_unix` + `pam_fprintd`（备份 `sddm.bak-20261213`），本次**未动**，不影响密码登录。

新增防回退：

- `/etc/pam.d/inir-lock`：只 `include password-auth` 的纯密码服务。
- `patches/apply-inir-lock-pam-password.sh`：给锁屏密码 `PamContext` 加 `config: "inir-lock"`（幂等，`inir update` 后重跑）。打完要 `inir restart`。

### 排障小工具

```bash
# 锁屏密码走哪个 PAM 服务、会不会先等指纹（最关键的一条）
printf '$USER\n' | qs --qs-pam-helper /etc/pam.d login $USER        # 应回 Password:
printf '$USER\n' | qs --qs-pam-helper /etc/pam.d inir-lock $USER    # 纯密码
# 谁握着 DRM master
sudo cat /sys/kernel/debug/dri/1/clients | awk 'NR==1 || / y /'
# 切回桌面 VT
sudo loginctl activate $(loginctl list-sessions --no-legend | awk '$4=="seat0"{print $1}')
```
