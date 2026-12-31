cask "claude-policy-radar" do
  version "2.2.0"
  sha256 "8607f517d33604b08aa2844337109cd634c6033e768e5e7a37d5927fe3ba21be"

  # Public distribution & GitHub Releases repository:
  #   APP_VERSION=2.2.0 ./scripts/package-cask.sh --update-cask --bundle-singbox
  url "https://github.com/jeffincn/claude-policy-radar-release/releases/download/v#{version}/ClaudePolicyRadar-#{version}-macos.zip"
  name "Claude Policy Radar"
  desc "Menu bar standalone sing-box VPN, AI Exit-Guard & traffic radar"
  homepage "https://github.com/jeffincn/claude-policy-radar-release"

  depends_on macos: :sonoma
  depends_on arch: :arm64

  app "Claude Policy Radar.app"

  postflight do
    app_path = "#{appdir}/Claude Policy Radar.app"
    local_cert = ENV["CODESIGN_IDENTITY"] || "ClaudePolicyRadar Local Signing"
    result = system_command "/usr/bin/security",
                            args:         ["find-identity", "-v", "-p", "codesigning"],
                            must_succeed: false,
                            print_stderr: false
    if result.stdout.include?("\"#{local_cert}\"")
      system_command "/usr/bin/codesign",
                     args: ["--force", "--deep", "--sign", local_cert, app_path],
                     sudo: false
      system_command "/usr/bin/codesign",
                     args: ["--verify", "--deep", "--strict", app_path],
                     sudo: false
    end
  end

  uninstall launchctl: "com.jeffincn.claude-policy-radar",
            quit:      "com.jeffincn.claude-policy-radar"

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
    Then reinstall/upgrade and clear quarantine if needed:
      brew reinstall --cask jeffincn/claude-policy-radar/claude-policy-radar
      xattr -dr com.apple.quarantine "/Applications/Claude Policy Radar.app"
  EOS
end
