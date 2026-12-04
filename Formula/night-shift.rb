class NightShift < Formula
  desc "Run non-urgent tasks when your GPU is free. Designed for pi users who hosts local models on Mac."
  homepage "https://github.com/tevino/night-shift"
  url "https://github.com/tevino/night-shift/releases/download/v0.54.6-alpha/ns-v0.54.6-alpha-arm64.tar.gz"
  sha256 "c262c8bd0241fd11d055f949222b8fce395a10ab316a061bc7a7717324bcf87a"
  version "0.54.6-alpha"

  depends_on arch: :arm64
  depends_on macos: :sonoma

  def install
    # The tarball's single top-level directory (nightshift-<version>/) is
    # auto-chdir'd into by Homebrew, so install the binary by bare name.
    bin.install "ns"
  end

  # brew services owns the daemon: Homebrew generates the plist (stable opt_bin
  # path) and manages start/stop/restart. Users start it explicitly — brew
  # never auto-starts a service on install (see caveats).
  service do
    run [opt_bin/"ns", "server", "run"]
    keep_alive true
  end

  # Best-effort migration off the old app-managed launchd agent (two agents
  # would fight over the same socket; task data is untouched). Modern brew runs
  # post_install sandboxed with an isolated HOME, hence:
  #   - real home from the passwd entry (Dir.home would be the sandbox tmp HOME)
  #   - never invoke a command that can fail — brew aborts the whole step on
  #     the first non-zero exit — so gate bootout on `launchctl list` output
  #   - guard the plist removal; when the sandbox blocks it, tell the user
  def post_install
    label = "com.tevinzhang.nightshift"
    home = Etc.getpwuid(Process.euid).dir
    old_plist = File.join(home, "Library/LaunchAgents/#{label}.plist")
    return unless File.exist?(old_plist)

    uid = `id -u`.strip
    loaded = `launchctl list 2>/dev/null`.include?(label)
    system "/bin/launchctl", "bootout", "gui/#{uid}/#{label}" if loaded
    # File.delete, not rm_f: rm_f silently swallows SystemCallError (EPERM
    # under a sandboxed post_install) and would claim success on a surviving file.
    begin
      File.delete(old_plist)
      opoo "removed the old app-managed launchd agent — brew services now manages the server"
    rescue SystemCallError
      opoo "could not remove #{old_plist} — remove it before 'brew services start night-shift':"
      opoo "  launchctl bootout gui/#{uid}/#{label} && rm #{old_plist}"
    end
  end

  def caveats
    <<~CAVEATS
      The Night Shift server runs as a launchd agent managed by brew services.
      Start it now and at login:
        brew services start night-shift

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
