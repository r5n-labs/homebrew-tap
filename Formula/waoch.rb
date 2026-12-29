class Waoch < Formula
  desc "Self-custody crypto wallet for the terminal (native Blood binary)"
  homepage "https://waoch.com"
  version "0.20.2"
  license "FSL-1.1-ALv2"

  depends_on "minisign" => :build

  on_macos do
    on_arm do
      url "https://releases.r5n.dev/waoch/v0.20.2/waoch-darwin-arm64.tar.gz", using: :nounzip
      sha256 "8e1a6e41e6ad14d7d074462e60b56fb3fd4642ffd2b321c0caf48f32006a8e14"

      resource "release-signature" do
        url "https://releases.r5n.dev/waoch/v0.20.2/waoch-darwin-arm64.tar.gz.minisig", using: :nounzip
        sha256 "5478cd92071eb903faa2a2c6b128cedc8849cf02c570f22694b542c0d1842fd5"
      end
    end
  end

  on_linux do
    on_intel do
      url "https://releases.r5n.dev/waoch/v0.20.2/waoch-linux-x64.tar.gz", using: :nounzip
      sha256 "8e1a6e41e6ad14d7d074462e60b56fb3fd4642ffd2b321c0caf48f32006a8e14"

      resource "release-signature" do
        url "https://releases.r5n.dev/waoch/v0.20.2/waoch-linux-x64.tar.gz.minisig", using: :nounzip
        sha256 "5478cd92071eb903faa2a2c6b128cedc8849cf02c570f22694b542c0d1842fd5"
      end
    end
  end

  def install
    File.umask(0022)
    archive = OS.mac? ? "waoch-darwin-arm64.tar.gz" : "waoch-linux-x64.tar.gz"
    resource("release-signature").stage(buildpath)
    system Formula["minisign"].opt_bin/"minisign", "-V",
           "-m", buildpath/archive,
           "-x", buildpath/"#{archive}.minisig",
           "-P", "RWS2NEa30Rmk0m4rvEJRhcel7J/TZhybn4Zof9yM3HGHqdpDR8c7sm+g"
    system "tar", "-xzf", buildpath/archive, "-C", buildpath
    bin.install "waoch"
    File.link(bin/"waoch", bin/"waoch-api")
  end

  service do
    run [opt_bin/"waoch", "daemon"]
    keep_alive true
    log_path var/"log/waoch-api.log"
    error_log_path var/"log/waoch-api.log"
  end

  test do
    assert_match "waoch", shell_output("#{bin}/waoch --help")
  end
end
