class NightShift < Formula
  desc "Run non-urgent tasks when your GPU is free. Designed for pi users who hosts local models on Mac."
  homepage "https://github.com/tevino/night-shift"
  version "0.51.0-alpha"
  url "https://github.com/tevino/night-shift/releases/download/v0.51.0-alpha/ns-v0.51.0-alpha-arm64.tar.gz"
  sha256 "ee459abb65ff2c66836047e9652f4d0df5dbeb4bf72c603ecdd0eabd1976fb1d"

  depends_on :macos => :sonoma
  depends_on :arch => :arm

  def install
    bin.install "nightshift-#{version}/ns"
  end

  test do
    system "#{bin}/ns", "status"
  end
end
