#!/usr/bin/env bash
# 让 iNiR 锁屏的"密码"框走纯密码 PAM 服务，不再被指纹特性截胡
#
# 问题（2026-12-15）：
#   LockContext.qml 里的密码 PamContext 没写 config，Quickshell 缺省用 PAM 服务
#   `login`；而 /etc/pam.d/login include system-auth。只要 authselect 开着
#   with-fingerprint，system-auth 里就有 `auth sufficient pam_fprintd.so`，
#   于是敲密码时 PAM 先去等指纹，iNiR 的 pamTimeoutTimer（10 秒）先到期：
#       WARN qml: [LockContext] PAM timeout - aborting conversation
#       pam: error while authenticating: Permission denied
#   结果就是"密码明明是对的，锁屏永远解不开"。
#
# 修法：
#   1) 系统侧建 /etc/pam.d/inir-lock（只 include password-auth，不含 pam_fprintd）。
#      见本仓库 docs/handover.md；需要 root，脚本里用 sudo 创建（已存在则跳过）。
#   2) QML 侧给密码 PamContext 加一行 `config: "inir-lock"`。
#      指纹按钮走自己的 modules/shared/lock/pam/fprintd.conf，互不影响。
#
# `inir update` 会用上游 LockContext.qml 覆盖，更新后重跑本脚本。
# 幂等：已经打过就跳过。
set -euo pipefail

pam_service=/etc/pam.d/inir-lock
live="${INIR_LOCK_CONTEXT:-$HOME/.config/quickshell/inir/modules/shared/lock/LockContext.qml}"

# ---- 1) 系统侧 PAM 服务 ----
if [ ! -f "$pam_service" ]; then
    sudo tee "$pam_service" >/dev/null <<'PAM'
#%PAM-1.0
# iNiR 锁屏"密码"认证专用服务（只走 password-auth，不含 pam_fprintd）
auth       include      password-auth
account    include      password-auth
password   include      password-auth
session    include      password-auth
PAM
    sudo chmod 644 "$pam_service"
    echo "已创建 $pam_service"
else
    echo "已存在 $pam_service，跳过"
fi

# ---- 2) QML 侧改 config ----
[ -f "$live" ] || { echo "找不到 $live"; exit 1; }

python3 - "$live" <<'PY'
import re
import sys

path = sys.argv[1]
src = open(path, encoding="utf-8").read()

if 'config: "inir-lock"' in src:
    print("LockContext.qml 已打过补丁，跳过")
    raise SystemExit(0)

# 只改"密码"那个 PamContext：它紧跟着 `id: pam`，指纹那个是 id: fingerPam
pattern = re.compile(r'(\n(\s*)id: pam\n)')
m = pattern.search(src)
if not m:
    print("没找到 `id: pam` 的 PamContext，可能上游结构变了，请手工检查")
    raise SystemExit(1)

indent = m.group(2)
inject = f'{indent}// 纯密码 PAM（/etc/pam.d/inir-lock），避免 with-fingerprint 截胡\n{indent}config: "inir-lock"\n'
src = src[:m.end(1)] + inject + src[m.end(1):]
open(path, "w", encoding="utf-8").write(src)
print(f"已给密码 PamContext 加上 config: \"inir-lock\"（{path}）")
PY

echo
echo "生效需要重载/重启外壳：inir restart"
echo "自检：printf '$USER\\n' | qs --qs-pam-helper /etc/pam.d inir-lock $USER   # 应出现 Password: 而不是 Place your finger"