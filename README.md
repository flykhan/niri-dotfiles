# niri + iNiR 桌面配置（dotfiles）

> flykhan 的 Fedora 44 桌面配置：**niri**（滚动平铺 Wayland 合成器）+ **iNiR**（Quickshell/qs-rs 桌面壳）。
> 这个仓库既是配置源，也是变更历史与备份。

- 机器：Fedora 44 Workstation，1920x1200，Intel Iris Xe，8 核
- 会话：SDDM（iNiR 的 ii-pixel 主题）→ niri
- 壳：iNiR 3.2.0（family = `iris`，主题 `tokyo-night`）
- 壁纸：必应每日图，systemd user timer 每天 07:01 更新

---

## 目录结构

```
files/                        # 与 $HOME 一一对应的镜像，restore 时原样拷回
├── .config/
│   ├── niri/                 # niri 配置（config.kdl + config.d/*.kdl，iNiR 接管后是模块化结构）
│   ├── inir/config.json      # iNiR 全部设置（88 KB，含 family/主题/面板/快捷键）
│   ├── kitty/kitty.conf      # Catppuccin Mocha 终端
│   ├── fuzzel/fuzzel.ini     # 启动器
│   ├── xdg-desktop-portal/portals.conf
│   ├── environment.d/cursor.conf
│   ├── gtk-3.0|gtk-4.0/settings.ini
│   └── systemd/user/         # inir.service / bing-wallpaper.{service,timer}
└── .local/
    ├── bin/bing-wallpaper.sh # 必应每日壁纸脚本
    └── share/applications/   # dsh/chrome/iNiR Files/iNiR 设置的启动项

gnome/                        # GNOME 侧的应用抽屉分类（dconf 导出，非 niri 使用）
docs/
├── handover.md               # 完整交接文档：架构、命令、踩坑、回退
├── UPGRADE-44-to-45.md       # 大版本升级 / 故障恢复速查表（TTY 可读）
└── bashrc.reference          # ~/.bashrc 备份参考（不自动覆盖）
tools/
├── save.sh                   # ★ 一键：同步 + 提交 + 推送
├── sync-in.sh                # 把 $HOME 的配置同步进 files/
├── restore.sh                # 把 files/ 恢复到 $HOME（先备份现有）
└── auto-save/                # 可选：每天自动提交的 systemd user timer
```

## 日常用法

```bash
cd ~/Projects/dotfiles-niri

# 改完配置（例如调了 iNiR 设置、改了 niri 键位）后，一条命令存档并推送
./tools/save.sh "调整了顶栏时钟格式"

# 看历史 / 回滚某个文件
git log --oneline
git diff HEAD~1 -- files/.config/niri/config.d/70-binds.kdl
git checkout HEAD~1 -- files/.config/inir/config.json && ./tools/restore.sh --only .config/inir
```

`save.sh` 做的事：`sync-in.sh`（把 `$HOME` 里那批路径覆盖到 `files/`）→ `git add -A` → 提交（信息带上时间戳）→ `git push`。**没有变化时不会产生空提交。**

## 恢复

```bash
# 全量恢复（会把现有配置先备份到 ~/backups/dotfiles-restore-<时间>/）
./tools/restore.sh

# 只恢复某几项
./tools/restore.sh --only .config/niri --only .config/kitty

# 只看会覆盖什么，不动文件
./tools/restore.sh --dry-run

# 恢复后
niri validate -c ~/.config/niri/config.kdl
systemctl --user daemon-reload
systemctl --user restart bing-wallpaper.timer
inir restart        # 或 inir stop && inir start
```

## 前提：哪些东西不在这个仓库里

这几个是**编译/下载产物**，不进 git（`docs/handover.md` 第 10 节有重建方法）：

| 部件 | 位置 |
|---|---|
| iNiR 运行时（qs-rs） | `~/.config/quickshell/inir`、`~/.local/share/inir`（`inir update` 拉取） |
| M3Shapes QML 插件 | `/usr/lib64/qt6/qml/M3Shapes` |
| libcava.so | `/usr/local/lib64/libcava.so`（必须用 g++ 编） |
| key-cli | `/usr/local/lib/key-cli/venv`、`/usr/local/bin/key` |
| SDDM ii-pixel 主题 | `/usr/share/sddm/themes/ii-pixel`（`inir/scripts/sddm/install-pixel-sddm.sh`） |

## ⚠️ 安全

**这个仓库必须保持 Private。** `files/.config/inir/config.json` 里有一项 `hotspot.password`（热点密码），以及各种路径/账户显示名。
公开前请先：`sed -i 's/"hotspot.password": "[^"]*"/"hotspot.password": ""/' files/.config/inir/config.json`

## 时间线

- 2026-12-05 从 GNOME 迁到 niri（当时用 waybar/mako，后来换成 Clavis 壳）
- 2026-12-06 换成 iNiR 3.2.0（family=iris）、SDDM ii-pixel 登录、必应每日壁纸、卸载 iNiR 带进来的 KDE 桌面组件
- 2026-12-06 **移除早期的 waybar/mako 与 Clavis 那一套**：仓库里删掉 `files/.config/{waybar,mako}`，系统里删掉 `/usr/local/bin/{qs,quickshell}`（225 MB）、`/etc/xdg/quickshell/clavis`、`/usr/lib64/qt6/qml/Clavis`、`clavis-shell.service`；旧文件仍能从 git 历史（`git show fd0d7b4`）或 `~/backups/removed-20261206/` 取回
- 详见 `docs/handover.md`