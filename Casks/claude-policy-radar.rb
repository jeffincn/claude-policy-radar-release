cask "claude-policy-radar" do
  version "2.1.1"
  sha256 "d12d5fe6b3abbc47fbb239ce664daf4bcf94efc05e0865cb75642db365293dd8"

  # Public distribution & GitHub Releases repository:
  #   APP_VERSION=2.1.1 ./scripts/package-cask.sh --update-cask --bundle-singbox
  url "https://github.com/jeffincn/claude-policy-radar-release/releases/download/v#{version}/ClaudePolicyRadar-#{version}-macos.zip"
  name "Claude Policy Radar"
  desc "macOS menu bar standalone sing-box VPN, AI Exit-Guard, Argo smart routing & traffic radar"
  homepage "https://github.com/jeffincn/claude-policy-radar-release"

  depends_on macos: ">= :sonoma"

  app "Claude Policy Radar.app"

  postflight do
    app_path = "#{appdir}/Claude Policy Radar.app"
    local_cert = ENV["CODESIGN_IDENTITY"] || "ClaudePolicyRadar Local Signing"
    identities = Utils.safe_popen_read("/usr/bin/security", "find-identity", "-v", "-p", "codesigning")
    if identities.include?("\"#{local_cert}\"")
      system_command "/usr/bin/codesign",
                     args: ["--force", "--deep", "--sign", local_cert, app_path],
                     sudo: false
      system_command "/usr/bin/codesign",
                     args: ["--verify", "--deep", "--strict", app_path],
                     sudo: false
    end
  end

  uninstall quit: "com.jeffincn.claude-policy-radar",
            launchctl: "com.jeffincn.claude-policy-radar"

  zap trash: [
    "~/.config/claude-policy-radar",
    "~/Library/LaunchAgents/com.jeffincn.claude-policy-radar.plist",
  ]

  caveats <<~EOS
    Claude Policy Radar includes a standalone sing-box VPN core with AI Exit-Guard,
    one-click Global System TUN switching, and read-only Karing/Clash subscription import.

    If macOS Gatekeeper blocks the first launch (unnotarized release), clear quarantine once:
      xattr -dr com.apple.quarantine "/Applications/Claude Policy Radar.app"

    To keep macOS permissions, notifications, and Cloud Sync Keychain identity consistent
    across upgrades, create a persistent local signing certificate once on this Mac:
      ./scripts/setup-local-signing.sh
    Then reinstall/upgrade with:
      brew reinstall --cask --no-quarantine jeffincn/claude-policy-radar/claude-policy-radar
  EOS
end
