---
name: claude-policy-radar-setup
description: Install, build, sign, upgrade, configure, and troubleshoot Claude Policy Radar (standalone sing-box VPN + Exit-Guard) on any macOS machine. Use when the user asks an Agent on a new or existing Mac to install Claude Policy Radar (from source or Homebrew Cask), register it in Launchpad, configure persistent local code signing or resolve Gatekeeper quarantine warnings, switch to Global System TUN mode safely, auto-import local Karing/Clash subscriptions, cut a Cask release, or wire up exit-guard-radar MCP and Skills.
---

# Claude Policy Radar — Installation, Signing, TUN & Operations Rules Skill

Follow this runbook whenever installing, upgrading, signing, or configuring **Claude Policy Radar** (standalone `sing-box` VPN core + AI Exit-Guard) on macOS (Sonoma 14.0+ / Sequoia 15.0+).

## 0. Non-Negotiable Safety & Privacy Rules

1. **Never expose secrets or raw connection credentials.**
   - Never print, log, commit, or echo subscription URLs with query tokens (`?token=...`), path-embedded tokens (`/s/<token>`, `/link/<token>`, `/link2/<token>`), UUIDs, passwords, WireGuard private keys, Clash API secrets, Argo `egressSecret`, or raw server/public IPs.
   - Always verify URLs are redacted before displaying them.
2. **Never break or displace existing user proxy/VPN connections without explicit confirmation.**
   - Never run destructive actions, kill `Karing.app`, or modify Karing/Clash config files.
   - Reading Karing (`karing_subscribe.json`) or Clash (`profiles.yaml`, `~/.config/clash/*.yaml`) is strictly **read-only**.
   - Any write via MCP (`vpn_control`, `vpn_manage_subscriptions`, `vpn_switch_node`, `vpn_set_lockdown`, `vpn_manage_rules`, `vpn_manage_topology_lanes`, `vpn_argo_optimize`) MUST preview with `dry_run: true` first, ask for user confirmation, and report `applied` and `verified` separately.
3. **Never loop on failures or permission prompts.**
   - If macOS admin authorization is cancelled, TCC denies access, or post-verification fails, stop immediately, preserve/roll back to the previous working mode, and report the exact blocker.
4. **Never bypass Exit-Guard.**
   - Protected AI services (`claude`, `openai`, `gemini`, `cloudflare`) MUST NEVER route to `direct` or `ProxyIP` nodes, and explicitly locked (`block_out`) services MUST remain locked until verified in an isolated sandbox or explicitly unlocked by the user.

---

## 1. Pre-Flight Environment Check (Always Run First)

Run read-only checks on the target Mac before choosing an installation path:

```bash
sw_vers
uname -m
command -v git swift python3 brew || true
security find-identity -v -p codesigning 2>/dev/null || true
ls -ld "/Applications/Claude Policy Radar.app" 2>/dev/null || true
```

Verify:
- macOS >= `14.0` (Sonoma / Sequoia).
- Note CPU architecture (`arm64` Apple Silicon vs `x86_64` Intel).
- Check whether `swift` (Xcode / Command Line Tools) and `git` are installed (needed for Path A source build), or whether Homebrew (`brew`) is installed (Path B Cask).

---

## 2. Choose Installation Path

| Scenario | Recommended Path | Gatekeeper Quarantine? | Auto-Update UX |
| --- | --- | --- | --- |
| Mac has `git` + Xcode CLT (`swift`) — **best for developer Macs** | **Path A: Source Build (`scripts/install.sh`)** | None (built & signed locally) | Best: in-app one-click online update (`scripts/update.sh` with `stash → pull → restore`) |
| Mac without Xcode CLT, or prefers Homebrew Cask | **Path B: Homebrew Cask (Self-Hosted Tap)** | Yes on first install/upgrade until `xattr -dr com.apple.quarantine` (unless notarized) | Run `brew upgrade --cask claude-policy-radar` when a new version is tagged |

### Path A: Source Build & Install to `/Applications` + Launchpad (Best for Developer Macs with SSH Access)

1. **Clone or sync private source repositories via SSH** (pick a clean workspace directory, e.g. `~/github` or `~/Workspace`):
   ```bash
   mkdir -p ~/Workspace && cd ~/Workspace
   # Clone main app repo (private — requires SSH key or authenticated GitHub CLI)
   git clone git@github.com:jeffincn/claude-policy-radar.git
   # Clone companion MCP & policy repo alongside it so build-app.sh bundles MCP & SKILLs automatically
   git clone git@github.com:jeffincn/vps-gateway-stack.git
   ```
   > **Git Sync Rule**: On existing checkouts with local edits, NEVER run raw `git pull --rebase` without stashing. Always follow `stash --include-untracked → fetch/merge → restore by exact SHA` (implemented in `scripts/update.sh` and `vps-gateway-stack/deploy/scripts/safe-git-sync.sh`). Abort immediately if unmerged conflict markers exist.

2. **Create a persistent local code-signing identity once per Mac** (strongly recommended so macOS Notifications, LaunchAgent, and Cloud Sync Keychain permissions survive future upgrades):
   ```bash
   cd ~/Workspace/claude-policy-radar
   bash scripts/setup-local-signing.sh
   ```
   - This creates a local trusted self-signed certificate named `"ClaudePolicyRadar Local Signing"` in the login keychain (prompts once for macOS password).
   - **Cross-Mac rule**: Each Mac generates its own independent local certificate — **do NOT copy private keys across Macs**. Updates will never fail due to different local certificates across Macs.

3. **Build, sign, install to `/Applications`, inject Agent MCP/Skills, and launch**:
   ```bash
   cd ~/Workspace/claude-policy-radar
   # Optional: also fetch & bundle official pinned sing-box binary inside the .app
   bash scripts/fetch-singbox.sh --dest build/vendor/sing-box
   # Build, install to "/Applications/Claude Policy Radar.app", sync MCP/Skills, and open app
   # Add --autostart if the user wants LaunchAgent login startup
   bash scripts/install.sh
   ```

4. **Ensure immediate Launchpad & Spotlight visibility** (without resetting the user's Launchpad folders):
   ```bash
   /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/Claude Policy Radar.app"
   ```
   > NEVER run `defaults write com.apple.dock ResetLaunchPad -bool true` (it scrambles the user's Launchpad folders).

---

### Path B: Homebrew Cask Install via Public Release Tap (Works on Any Mac — No Private Repo Auth Needed)

The public release & Homebrew Tap repository is `https://github.com/jeffincn/claude-policy-radar-release` (contains ONLY the Cask formula, Release zip with bundled `sing-box` & MCP fallback, signing helper, and Skills — zero private source or credentials).

1. **Tap and install** (Homebrew 7.x compatible — do **NOT** pass `--no-quarantine`, which was removed in Homebrew 7.x):
   ```bash
   brew tap jeffincn/claude-policy-radar https://github.com/jeffincn/claude-policy-radar-release.git
   brew install --cask jeffincn/claude-policy-radar/claude-policy-radar
   ```
2. **Clear Gatekeeper quarantine attribute** (required after first install and after `brew upgrade` on unnotarized releases):
   ```bash
   xattr -dr com.apple.quarantine "/Applications/Claude Policy Radar.app"
   ```
3. **Optional one-time persistent local signing** (prevents macOS permissions/Keychain resets across `brew upgrade`):
   - Run `setup-local-signing.sh` (available in the public release repo's `scripts/setup-local-signing.sh`) once on that Mac to create `"ClaudePolicyRadar Local Signing"`.
   - `Casks/claude-policy-radar.rb`'s `postflight` automatically detects `"ClaudePolicyRadar Local Signing"` and re-signs `/Applications/Claude Policy Radar.app` on every `brew install` / `brew upgrade` / `brew reinstall`.
4. **Refresh Launchpad, wire up bundled MCP/Skills, & launch**:
   ```bash
   /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/Claude Policy Radar.app"
   python3 "/Applications/Claude Policy Radar.app/Contents/Resources/mcp/install-agent-integrations.py" --apply
   open -a "/Applications/Claude Policy Radar.app"
   ```

---

## 3. Signing & Cask Release Rules (For Maintainers Cutting a Release)

- **Why ad-hoc (`sign=-`) causes friction**: Ad-hoc signatures change CDHash on every build, causing macOS to re-prompt for Notifications and Cloud Sync Keychain access, and triggering Gatekeeper `"damaged / unverified developer"` errors when downloaded via Cask.
- **Cutting a self-hosted Cask release**:
  1. Always **increment `APP_VERSION`** (e.g. `2.1.0` → `2.1.1`); `brew upgrade` compares `version` in `Casks/claude-policy-radar.rb` and skips if unchanged.
  2. Package with bundled `sing-box` and update the Cask SHA-256 automatically:
     ```bash
     APP_VERSION=2.1.1 bash scripts/package-cask.sh --update-cask --bundle-singbox
     ```
  3. Upload `build/release/ClaudePolicyRadar-<version>-macos.zip` to the **public** release repository `jeffincn/claude-policy-radar-release` (`v<version>`), and update `Casks/claude-policy-radar.rb` in `jeffincn/claude-policy-radar-release`.
- **Upgrading to zero-warning public distribution** (requires Apple Developer Program):
  - Sign `.app` and embedded `sing-box` with `Developer ID Application` + `--options runtime --timestamp`, notarize with `xcrun notarytool submit ... --wait`, and staple with `xcrun stapler staple`.

---

## 4. Post-Install Configuration & Operational Rules

### 4.1 Standalone `sing-box` Core Verification
- Required binary tags: `with_utls`, `with_quic`, `with_wireguard`, `with_clash_api`, `with_tailscale`.
- Lookup order: `.app/Contents/Resources/bin/sing-box` → `<repo>/build/vendor/sing-box` → `~/.config/claude-policy-radar/bin/sing-box` → `/opt/homebrew/bin/sing-box` → `/usr/local/bin/sing-box` → `PATH`.
- If missing, download & SHA-256 verify via UI (`内核与 TUN` → `一键下载 sing-box 内核`) or `bash scripts/fetch-singbox.sh`.

### 4.2 Auto-Importing Local Karing / Clash Subscriptions (Read-Only)
- Supported local sources (scanned strictly read-only):
  - **Karing**: `~/Library/Group Containers/group.com.nebula.karing/karing_subscribe.json` (also `~/Library/Application Support/karing/`). Imports remote URLs, cached nodes (stripping Karing-only keys `groupid`, `attach`, `latency`, `outlet_ip`, `outlet_region`), and compliant local Tailscale endpoints (e.g. `TS-Tokyo`).
  - **Clash Verge / Rev**: `~/Library/Application Support/io.github.clash-verge-rev.clash-verge-rev/profiles.yaml` and `profiles/*.yaml`.
  - **Clash / Mihomo / ClashX**: `~/.config/clash/*.yaml`, `~/.config/mihomo/*.yaml`, `~/Library/Application Support/ClashX/*.yaml`.
- **In UI**: Open `VPN 控制台` → `订阅管理` → click `导入 Karing/Clash` (first empty launch also auto-discovers and imports enabled subscriptions).
- **Via MCP** (`exit-guard-radar` v1.11.0+):
  1. Inspect current subscriptions, `tailscale_endpoint_details`, & duplicate-tag health: `vpn_manage_subscriptions(action="list")` (verify `duplicate_tag_count == 0`).
  2. Scan local clients: `vpn_manage_subscriptions(action="discover_local")`.
  3. Preview before importing: `vpn_manage_subscriptions(action="import_local", dry_run=true)`, then after user approval run `dry_run=false`.
  4. Toggle/remove Tailscale endpoints or delete subscriptions safely: `vpn_manage_subscriptions(action="toggle_endpoint"|"delete_endpoint"|"delete", ..., dry_run=true)` first; deleting removes associated nodes/endpoints, prunes dangling unlocked selections, and preserves locked AI services.

### 4.3 One-Click Global System TUN Mode & Karing Coexistence Rules
- **Accurate Karing TUN conflict rule**:
  - **Source of truth is `scutil --nc list`**. A conflict exists ONLY when a Karing VPN service is `(Connected)` or `(Connecting)` (e.g. `"Karing (system)"`).
  - An idle resident `com.nebula.karing.karingServiceSE` System Extension process with all Karing VPN entries `(Disconnected)` is **NOT** a conflict.
- **One-click switch in UI** (always shows a dynamic confirmation prompt listing exact steps):
  - Available in **Menu Bar Popover (`切 TUN`)**, **VPN Workbench Sidebar (`全局 TUN`)**, and **「内核与 TUN」tab (`一键切换全局 TUN`)**.
  - Automatically orchestrates: (1) single admin-password install/repair of LaunchDaemon `com.jeffincn.claude-policy-radar.core` if needed → (2) clean `scutil --nc stop` of active Karing TUN without killing Karing or editing its config → (3) stop Mode A, switch to `.systemTun` with Tailscale `100.64.0.0/10` exclude + FakeIP + IPv6 leak guard, post-verify daemon running, and automatically roll back to previous mode on failure.
- **Switching via MCP**:
  - Preview first: `vpn_control(action="switch_to_tun", dry_run=true)`.
  - If `requires_admin_install: true` / `TUN_DAEMON_INSTALL_REQUIRED`, stop and instruct the user to click `切 TUN` / `一键切换全局 TUN` in the macOS UI for the single admin prompt.
  - If Karing TUN is actively connected, ask user approval before passing `disconnect_karing_tun: true`.

### 4.4 Register MCP & Skills into All Local Agents
Run the idempotent cross-agent installer (works either from the private repo OR directly from the bundled Cask `.app` — auto-backs up existing configs):

```bash
# If installed via Homebrew Cask (no source repo required):
python3 "/Applications/Claude Policy Radar.app/Contents/Resources/mcp/install-agent-integrations.py" --apply

# Or from local source checkout:
python3 ~/Workspace/vps-gateway-stack/deploy/mcp/install-agent-integrations.py --apply
```

- Installs `exit-guard-radar` MCP server + `exit-guard-radar` & `claude-policy-radar-setup` Skills into Claude Code, OpenAI Codex, Cursor, Antigravity/Gemini, DeepSeek Harness, Grok, Muse, and universal `~/.agents/skills/`.
- **Important**: Remind the user to **reconnect existing MCP sessions** (or start a new chat session) so newly added/updated MCP tools (`vpn_manage_subscriptions`, `vpn_control(action="switch_to_tun")`, etc.) appear in `tools/list`.

---

## 5. Post-Install Verification Checklist

Run these read-only checks after installation and report results clearly:

1. **App running & crash-free**:
   ```bash
   pgrep -xl ClaudePolicyRadar
   ls -ld "/Applications/Claude Policy Radar.app"
   ls -lt ~/Library/Logs/DiagnosticReports/ 2>/dev/null | grep -i ClaudePolicyRadar | head -n 3 || true
   ```
2. **MCP server reachable via fresh CLI / stdio** (zero disruption to network):
   ```bash
   python3 ~/Workspace/vps-gateway-stack/deploy/mcp/exit_guard_mcp.py --capabilities
   python3 ~/Workspace/vps-gateway-stack/deploy/mcp/exit_guard_mcp.py --vpn-status
   python3 ~/Workspace/vps-gateway-stack/deploy/mcp/exit_guard_mcp.py --vpn-subscriptions
   ```
3. **Confirm key invariants**:
   - `capabilities.server_version >= 1.11.0`
   - `vpn-subscriptions.listed.duplicate_tag_count == 0`
   - `vpn-status.karing_coexistence.karing_tun_connected` matches `scutil --nc list`
   - Zero raw tokens, secrets, or unmasked server IPs in output.
