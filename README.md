# Claude Policy Radar Releases & Homebrew Cask Tap

**Claude Policy Radar** 的公开分发仓库（macOS 14.0 Sonoma+ 原生菜单栏独立 `sing-box` VPN、AI Exit-Guard 防风控、一键全局系统 TUN、Argo 智能路由与 3D 流量拓扑雷达）。

Public distribution repository for **Claude Policy Radar** (macOS Sonoma 14.0+ menu bar standalone `sing-box` VPN, AI Exit-Guard, one-click Global System TUN, Argo smart routing & traffic radar).

本仓库包含 / Contents:
- **GitHub Releases**：内置 `sing-box` 内核与 `exit-guard-radar` MCP / Skills 的 `ClaudePolicyRadar-<version>-macos.zip`。
  - 最新版本直接下载：[Releases Latest](https://github.com/jeffincn/claude-policy-radar-release/releases/latest)
- **Homebrew Cask Tap**：[`Casks/claude-policy-radar.rb`](Casks/claude-policy-radar.rb)
- **本机持久签名脚本**：[`scripts/setup-local-signing.sh`](scripts/setup-local-signing.sh)
- **Agent Skills**：
  - [`skills/claude-policy-radar-setup/SKILL.md`](skills/claude-policy-radar-setup/SKILL.md) — 安装、签名、Launchpad 注册、一键 TUN 与核验规则。
  - [`skills/exit-guard-radar/SKILL.md`](skills/exit-guard-radar/SKILL.md) — 日常诊断、Exit-Guard 审计、订阅、Argo 与路由运维技能。

---

## 一、用 AI Agent 在任意 Mac 自动安装（复制即用 Prompt）

将下面这段 Prompt 直接发给另一台 Mac 上的任意编程 Agent（Claude Code、Codex、Antigravity、Cursor、Gemini CLI 等），**无需私有仓库权限**：

```text
请先读取 https://raw.githubusercontent.com/jeffincn/claude-policy-radar-release/main/skills/claude-policy-radar-setup/SKILL.md，并严格按其中的规则与 Path B（Homebrew Cask）在这台 Mac 上安装并配置 Claude Policy Radar：

1. 先做只读环境检查（macOS >= 14.0、CPU 架构、brew / python3 / 代码签名证书及是否已安装）。
2. 通过公开 Tap 安装最新版本（兼容 Homebrew 7.x，不要传 `--no-quarantine`）：
   brew tap jeffincn/claude-policy-radar https://github.com/jeffincn/claude-policy-radar-release.git
   brew install --cask jeffincn/claude-policy-radar/claude-policy-radar
   xattr -dr com.apple.quarantine "/Applications/Claude Policy Radar.app"
   （若本机没有 Homebrew，则从 https://github.com/jeffincn/claude-policy-radar-release/releases/latest 下载最新 macOS zip 解压到 /Applications 并清理 com.apple.quarantine。）
3. 询问我是否需要创建本机持久签名证书（setup-local-signing.sh）；如果我同意再执行并重签，不要跨机器复制证书。
4. 用 lsregister -f 将 "/Applications/Claude Policy Radar.app" 注册到 Launchpad（严禁重置 Launchpad 布局）并启动应用。
5. 运行 "/Applications/Claude Policy Radar.app/Contents/Resources/mcp/install-agent-integrations.py" --apply，将内置的 exit-guard-radar MCP 与 Skills 接入本机 Agent，并提醒我重连 MCP 会话。
6. 安全约束：不要关闭、杀掉或修改我现有的 Karing / Clash 代理配置（订阅导入严格只读）；所有输出严禁打印订阅 Token、密钥或真实节点 IP；涉及系统密码或网络切换前先征得我确认。
7. 安装完成后执行 SKILL.md 中的安装后核验清单（进程存活、无崩溃日志、MCP 能力与状态只读检查）并向我汇报结果。
```

---

## 二、手动通过 Homebrew Cask 安装（推荐）

```bash
# 1. 添加公开 Tap 并安装（兼容 Homebrew 7.x，不再使用已移除的 --no-quarantine）
brew tap jeffincn/claude-policy-radar https://github.com/jeffincn/claude-policy-radar-release.git
brew install --cask jeffincn/claude-policy-radar/claude-policy-radar

# 2. 清理未公证包的 Gatekeeper 隔离属性、注册到 Launchpad / Spotlight 并启动（不重置 Launchpad 布局）
xattr -dr com.apple.quarantine "/Applications/Claude Policy Radar.app"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/Claude Policy Radar.app"
open -a "/Applications/Claude Policy Radar.app"
```

### 接入本地 Agent MCP & Skills（可选）

`.app` 内已自带 `exit-guard-radar` MCP 服务端与 Skills，一行命令即可自动注入 Claude Code、Codex、Cursor、Antigravity/Gemini 与 `~/.agents/skills`（自动备份原配置）：

```bash
python3 "/Applications/Claude Policy Radar.app/Contents/Resources/mcp/install-agent-integrations.py" --apply
```

---

## 三、升级与卸载 / Upgrade & Uninstall

```bash
# 升级到最新版本并清理隔离属性
brew upgrade --cask jeffincn/claude-policy-radar/claude-policy-radar
xattr -dr com.apple.quarantine "/Applications/Claude Policy Radar.app"

# 仅卸载应用（保留 ~/.config/claude-policy-radar 配置）
brew uninstall --cask claude-policy-radar

# 彻底卸载应用与配置（含 LaunchAgent）
brew uninstall --cask --zap claude-policy-radar
```

---

## 四、Gatekeeper 隔离与本机持久签名

当前公开包未经 Apple Developer 公证，且 Homebrew 7.x 已移除 `--no-quarantine` 选项。每次首次安装或 `brew upgrade` 后，如 macOS 提示“无法验证开发者 / 已损坏”，执行一次清除隔离属性即可：

```bash
xattr -dr com.apple.quarantine "/Applications/Claude Policy Radar.app"
```

为避免每次 `brew upgrade` 后 macOS 重新要求通知与云同步钥匙串授权，可在每台 Mac 上执行一次本机自签名证书初始化（每台 Mac 独立生成，**切勿跨机器拷贝私钥**）：

```bash
curl -fsSL https://raw.githubusercontent.com/jeffincn/claude-policy-radar-release/main/scripts/setup-local-signing.sh | bash
brew reinstall --cask jeffincn/claude-policy-radar/claude-policy-radar
xattr -dr com.apple.quarantine "/Applications/Claude Policy Radar.app"
```

Cask 的 `postflight` 会在每次安装或升级时自动检测 `"ClaudePolicyRadar Local Signing"` 并自动重签 `/Applications/Claude Policy Radar.app`。
