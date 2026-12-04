class NightShift < Formula
  desc "Run non-urgent tasks when your GPU is free. Designed for pi users who hosts local models on Mac."
  homepage "https://github.com/tevino/night-shift"
  url "https://github.com/tevino/night-shift/releases/download/v0.54.1-alpha/ns-v0.54.1-alpha-arm64.tar.gz"
  sha256 "167d20d63837c10a3f21ca2eea32c68d40cb733ea55968102a854fce965900b4"
  version "0.54.1-alpha"

  depends_on arch: :arm64
  depends_on macos: :sonoma

  def install
    bin.install "nightshift-#{version}/ns"
  end

  # brew services owns the daemon: Homebrew generates the plist (stable opt_bin
  # path); post_install bootstraps it on install.
  service do
    run [opt_bin/"ns", "server", "run"]
    keep_alive true
  end

  # brew services owns the daemon: Homebrew generates the plist (stable opt_bin
  # path), but `brew install` only WRITES it — it does not load it. post_install
  # bootstraps it so the server is up right after install. It also migrates off
  # the old app-managed launchd agent if present (two agents would fight over
  # the same socket; task data is untouched).
  def post_install
    uid = `id -u`.strip
    home = Dir.home

    old_plist = File.join(home, "Library/LaunchAgents/com.tevinzhang.nightshift.plist")
    if File.exist?(old_plist)
      begin
        system "/bin/launchctl", "bootout", "gui/#{uid}/com.tevinzhang.nightshift"
      rescue ErrorDuringExecution
        nil # not loaded — nothing to boot out
      end
      rm_f old_plist
      opoo "removed the old app-managed launchd agent — brew services now manages the server"
    end

    plist = File.join(home, "Library/LaunchAgents/homebrew.mxcl.night-shift.plist")
    return unless File.exist?(plist)
    begin
      system "/bin/launchctl", "bootstrap", "gui/#{uid}", plist
    rescue ErrorDuringExecution
      nil # already loaded (e.g. brew upgrade) — brew services owns it from here
    end
  end

  def caveats
    <<~CAVEATS
      The Night Shift server runs as a launchd agent managed by brew services
      (started automatically on install).

      After upgrading (brew upgrade night-shift), restart the server so it
      runs the new binary:
        brew services restart night-shift

      State: ns server status · service info: brew services info night-shift
    CAVEATS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/ns help")
  end
end
