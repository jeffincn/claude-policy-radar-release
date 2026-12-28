# Claude Policy Radar Releases & Homebrew Cask Tap

Public distribution repository for **Claude Policy Radar** (macOS Sonoma 14.0+ menu bar standalone `sing-box` VPN, AI Exit-Guard, Argo smart routing & traffic radar).

This repository hosts:
- **GitHub Releases**: Pre-packaged `ClaudePolicyRadar-<version>-macos.zip` archives (with bundled `sing-box` core and `exit-guard-radar` MCP & Skills).
- **Homebrew Cask Tap**: [`Casks/claude-policy-radar.rb`](Casks/claude-policy-radar.rb).
- **Persistent Local Signing Helper**: [`scripts/setup-local-signing.sh`](scripts/setup-local-signing.sh).
- **Agent Skills**:
  - [`skills/claude-policy-radar-setup/SKILL.md`](skills/claude-policy-radar-setup/SKILL.md) — Automated installation, signing, Launchpad registration, and one-click TUN setup runbook.
  - [`skills/exit-guard-radar/SKILL.md`](skills/exit-guard-radar/SKILL.md) — Daily diagnostics, Exit-Guard audit, subscription, Argo, and routing operations skill.

---

## Install via Homebrew Cask (Recommended)

```bash
brew tap jeffincn/claude-policy-radar https://github.com/jeffincn/claude-policy-radar-release.git
brew install --cask --no-quarantine jeffincn/claude-policy-radar/claude-policy-radar
```

Register immediately in Launchpad / Spotlight and launch:

```bash
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Applications/Claude Policy Radar.app"
open -a "/Applications/Claude Policy Radar.app"
```

### Wire Up Agent MCP & Skills (Optional)

The `.app` bundle includes the `exit-guard-radar` MCP server and Skills. Install them across Claude Code, Codex, Cursor, Antigravity/Gemini, and `~/.agents/skills`:

```bash
python3 "/Applications/Claude Policy Radar.app/Contents/Resources/mcp/install-agent-integrations.py" --apply
```

---

## Upgrade & Uninstall

```bash
# Upgrade to latest release
brew upgrade --cask jeffincn/claude-policy-radar/claude-policy-radar

# Uninstall app (keeps ~/.config/claude-policy-radar)
brew uninstall --cask claude-policy-radar

# Full uninstall including config & LaunchAgent
brew uninstall --cask --zap claude-policy-radar
```

---

## Gatekeeper Quarantine & Persistent Local Signing

Releases are currently unnotarized. If `--no-quarantine` was omitted and macOS reports the app is damaged or from an unidentified developer, clear the quarantine flag once:

```bash
xattr -dr com.apple.quarantine "/Applications/Claude Policy Radar.app"
```

To keep macOS Notifications, LaunchAgent, and Cloud Sync Keychain permissions stable across future upgrades on a Mac, create a local self-signed signing certificate once (each Mac generates its own independent certificate — do not copy private keys between Macs):

```bash
curl -fsSL https://raw.githubusercontent.com/jeffincn/claude-policy-radar-release/main/scripts/setup-local-signing.sh | bash
brew reinstall --cask --no-quarantine jeffincn/claude-policy-radar/claude-policy-radar
```

The Cask `postflight` hook automatically detects `"ClaudePolicyRadar Local Signing"` and re-signs `/Applications/Claude Policy Radar.app` on every install or upgrade.

---

## Install with an AI Agent on Another Mac

Paste this prompt to any coding agent (Claude Code, Codex, Antigravity, Cursor, etc.) on another Mac — no private repository access required:

> Please read `https://raw.githubusercontent.com/jeffincn/claude-policy-radar-release/main/skills/claude-policy-radar-setup/SKILL.md` and follow **Path B (Homebrew Cask)** to install Claude Policy Radar on this Mac, configure Launchpad visibility, wire up the bundled `exit-guard-radar` MCP & Skills, and run the post-install verification checklist.
