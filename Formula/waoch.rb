class Waoch < Formula
  desc "Self-custody crypto wallet for the terminal (native Blood binary)"
  homepage "https://waoch.com"
  url "https://releases.r5n.dev/waoch/v0.20.3/waoch-darwin-arm64.tar.gz", using: :nounzip
  version "0.20.3"
  sha256 "58025f22ec9dad140b211ce18a59d233d3090401be673986a86a2e1384511888"
  license "FSL-1.1-ALv2"

  depends_on "minisign" => :build
  depends_on arch: :arm64
  depends_on "libsodium"
  depends_on :macos
  depends_on "openssl@4"

  resource "release-signature" do
    url "https://releases.r5n.dev/waoch/v0.20.3/waoch-darwin-arm64.tar.gz.minisig", using: :nounzip
    sha256 "ff63a73ce91a72644c1de811e932037a0bf96856b03438adab7194f41382aab1"
  end

  def install
    File.umask(0022)
    archive = "waoch-darwin-arm64.tar.gz"
    resource("release-signature").stage(buildpath)
    system formula_opt_bin("minisign")/"minisign", "-V",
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
    # One frame of the app, without starting the daemon.
    assert_match "WAOCH", shell_output("#{bin}/waoch --snapshot")
  end
end
