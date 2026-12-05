================================================================
 FEDORA 44 -> 45 UPGRADE / DISASTER RECOVERY CHEAT SHEET
 本文件放在 ~/backups/ 下，TTY 里也能看（上半部分是纯 ASCII）
 生成时间: 2026-12-06    机器: __USER__@__HOST__    桌面: niri + iNiR 3.2.0
================================================================

[0] 这份文件在哪 / 有哪些备份
  ~/backups/UPGRADE-44-to-45.md              <- 本文件
  ~/backups/niri-inir-README.md              <- 完整交接文档（本文件的全部细节）
  ~/backups/niri-inir-config-20261206-0405/  <- 最新配置备份（含 RESTORE.md）
  ~/backups/niri-inir-config-20261206-0405.tar.gz
  ~/backups/niri-full-backup-20261205-2251.tar.gz  <- 更早的 waybar 时代备份
  夸克网盘: 手机APPS备份/rikkahub_workspace/docs/02_备份与同步/niri-inir-config-20261206-0405/

[1] BEFORE UPGRADE (ASCII commands)
  inir stop
  tar -czf ~/backups/pre-upgrade-$(date +%F).tar.gz \
      ~/.config/niri ~/.config/inir ~/.config/quickshell \
      ~/.local/bin/bing-wallpaper.sh \
      ~/.config/systemd/user/inir.service \
      ~/.config/systemd/user/bing-wallpaper.service \
      ~/.config/systemd/user/bing-wallpaper.timer
  sudo dnf upgrade --refresh
  sudo dnf system-upgrade download --releasever=45 --allowerasing
  sudo dnf system-upgrade reboot

[2] AFTER UPGRADE (ASCII commands)
  niri validate -c ~/.config/niri/config.kdl
  inir doctor
  inir update
  cd ~/Projects/inir && INIR_SDDM_AUTO_APPLY=yes INIR_SDDM_ENABLE_SERVICE=yes \
      INIR_SDDM_GREETER=niri ./scripts/sddm/install-pixel-sddm.sh
  systemctl --user daemon-reload
  inir logs

[3] IF THE SHELL DOES NOT START (TTY: Ctrl+Alt+F3)
  # 1. 先看是不是 iNiR 的问题
  inir logs
  inir doctor

  # 2. 缺 M3Shapes（报 module "M3Shapes" is not installed）
  cd ~/Projects/m3shapes && cmake -B build -DCMAKE_INSTALL_PREFIX=/usr \
      && ninja -C build && sudo cmake --install build

  # 3. cava 符号错（undefined symbol: _Z9cava_initijiidii）——必须用 g++ 不能 gcc
  cd ~/Projects/cava-lib && g++ -x c++ -fpermissive -O2 -fPIC -shared \
      -o libcava.so cavacore.c -lfftw3 -lm && sudo cp libcava.so /usr/local/lib64/ \
      && sudo ldconfig

  # 4. key-cli 坏了（Python 大版本跳会把 venv 废掉）
  cd ~/Projects/key-cli && python3 -m venv .venv \
      && .venv/bin/pip install -e '.[dev]' \
      && cmake -S native -B native/build -G Ninja && cmake --build native/build
  # 然后按 README 第 10 节重新部署到 /usr/local/lib/key-cli/venv

  # 5. 完全退回 TTY 可用的图形环境（GNOME 仍然装着）
  sudo systemctl disable --now sddm
  sudo systemctl enable --force gdm
  sudo reboot

  # 6. 退回 iNiR 之前的配置（waybar/mako 时代）
  inir stop
  mv ~/.config/niri/config.kdl ~/.config/niri/config.kdl.inir
  tar -xzf ~/backups/niri-full-backup-20261205-2251.tar.gz -C ~
  niri validate -c ~/.config/niri/config.kdl

[4] 为什么上部是 ASCII
  TTY 控制台默认字体通常没有中文字形，中文会显示成方块。
  命令都在上面，中文解释在下面。

================================================================
 以下为中文说明（在终端模拟器里看更舒服）
================================================================

## 一、升级前的三个理由
1. **niri 不是 Fedora 测试过的路径**：官方只测 Workstation(GNOME)。niri 的 KDL 语法和
   `niri msg action` 动作名在大版本之间被删改过（25.05→26.04 就删了 `toggle-touchpad`、
   `move-column-to-new-workspace-below/above`），升级后必须 `niri validate` 一次。
2. **非 rpm 部件会失配**：M3Shapes、libcava、key-cli venv、ii-pixel 主题都是我/脚本直接
   写进 /usr 或 /usr/local 的，dnf 不认识它们。Qt 6 或 Python 一跳版本就可能失效。
3. **留一个能上网查资料的桌面**：gdm + gnome-shell 还在（`rpm -q --whatrequires gnome-shell`
   里就有 gdm），升级翻车时按 `Ctrl+Alt+F3` 进 TTY，或者 `systemctl start gdm` 起 GNOME。

## 二、升级后按顺序检查（出问题就停在这一步）
| 顺序 | 命令 | 期望 |
|---|---|---|
| 1 | `niri validate -c ~/.config/niri/config.kdl` | `config is valid` |
| 2 | `inir doctor` | 列出缺的可选依赖，不应有致命错误 |
| 3 | `inir update` | 更新 iNiR 本体 + 预编译 parts |
| 4 | 重跑 `install-pixel-sddm.sh` | 登录界面还是 ii-pixel |
| 5 | `systemctl --user daemon-reload` | 让 inir.service 等单元重新加载 |
| 6 | `inir logs` | 壳正常起来 |

## 三、非 rpm 部件清单（升级后可能要重建）

| 部件 | 位置 | 装法 | 坏了的表现 | 修复 |
|---|---|---|---|---|
| M3Shapes | `/usr/lib64/qt6/qml/M3Shapes` | cmake 装到 /usr | `module "M3Shapes" is not installed` | 见 [3]-2 |
| libcava.so | `/usr/local/lib64/libcava.so`、`/usr/local/include/cava/`、`/usr/local/lib64/pkgconfig/libcava.pc` | g++ 从 cava `cavalib` 分支编 | `undefined symbol: _Z9cava_initijiidii` | 见 [3]-3 |
| key-cli | `/usr/local/lib/key-cli/venv`、`/usr/local/bin/key`、`/usr/local/bin/key-sysmon` | pip wheel + venv 手工部署 | `key version` 报错、CapsLock/录音/IPC 失效 | 见 [3]-4 |
| ii-pixel SDDM 主题 | `/usr/share/sddm/themes/ii-pixel`、`/etc/sddm.conf.d/9{8,9}-inir-*.conf`、`/usr/share/inir/sddm/niri-greeter.kdl` | iNiR 脚本 | 登录界面变默认/黑屏 | 重跑 install-pixel-sddm.sh |
| iNiR 本体 | `~/.config/quickshell/inir`、`~/.local/bin/inir`、`~/.local/share/inir` | `./setup install` | 壳起不来 | `inir update`，必要时重装 |
| 必应壁纸 | `~/.local/bin/bing-wallpaper.sh` + `~/.config/systemd/user/bing-wallpaper.{service,timer}` | 自写 | 不自动换壁纸 | `systemctl --user daemon-reload && systemctl --user restart bing-wallpaper.timer` |
| quickshell + Clavis（已停用） | `/usr/local/bin/{quickshell,qs}`、`/usr/local/lib64/qt6/qml/Clavis` | 源码 cmake | —— | 可直接删 |

**rpm 管、不用管的**：niri、awww 0.12.1（壁纸后端）、sddm、qt6 全家、
plasma-integration / kf6-frameworkintegration / breeze-gtk / kvantum / kde-cli-tools / kdialog。

## 四、当前系统关键状态（升级前后都对照一下）
- 登录器：sddm enabled、gdm disabled、`display-manager.service -> sddm.service`
- 默认用户/会话：`/var/lib/sddm/state.conf` = `[Last] User=$USER Session=niri.desktop`
- 默认会话：`/var/lib/AccountsService/users/$USER` 含 `XSession=niri`
- iNiR：`inir version` = 3.2.0，family = iris，theme = tokyo-night
- 自动上锁：`idle.lockTimeout = 600`（本机 PAM 先等指纹约 40 秒，无人值守别让它锁）
- 壁纸：`~/Pictures/Wallpapers/`，必应每日 07:01 由 timer 更新
- 磁盘：`/dev/nvme0n1p2` 448G，已用约 45%，剩约 249G

## 五、常用救援命令速查
```bash
systemctl --user status inir.service        # 壳的服务状态
journalctl --user -u inir.service -n 100    # 壳的日志
qs -c clavis ipc show                       # （Clavis 已停用，仅备查）
inir ipc bar show                           # iNiR IPC 示例
niri msg --json workspaces                  # 工作区结构
```

================================================================
 结束。改完任何东西后记得 `niri validate` + `inir restart`。
================================================================