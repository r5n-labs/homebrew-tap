class Waoch < Formula
  desc "Self-custody crypto wallet for the terminal"
  homepage "https://waoch.com"
  version "0.17.2"
  license "FSL-1.1-ALv2"

  depends_on "minisign" => :build

  # Preserve the release app through Homebrew's post-install cleaner too.
  skip_clean "bin/WaochTouchID.app"

  on_macos do
    if Hardware::CPU.arm?
      url "https://releases.r5n.dev/waoch/v0.17.2/waoch-darwin-arm64.tar.gz", using: :nounzip
      sha256 "1ae5a8553e5fca539ad444d425af30266d9ab872b0f0acf104289cf413759606"

      resource "release-signature" do
        url "https://releases.r5n.dev/waoch/v0.17.2/waoch-darwin-arm64.tar.gz.minisig", using: :nounzip
        sha256 "103c4cc45a7d54e97c86fc062fd4804edfc73c89f5d3fcde972718043d15e01c"
      end
    else
      url "https://releases.r5n.dev/waoch/v0.17.2/waoch-darwin-x64.tar.gz", using: :nounzip
      sha256 "70b8f36c1cdd1769230c7c51edce79c440250f4ccce0bbe8c69696acf3b521fe"

      resource "release-signature" do
        url "https://releases.r5n.dev/waoch/v0.17.2/waoch-darwin-x64.tar.gz.minisig", using: :nounzip
        sha256 "b5537f88864e33fb8d3de981578e95f7cebb94ee1916d2061969bd07276c252d"
      end
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://releases.r5n.dev/waoch/v0.17.2/waoch-linux-arm64.tar.gz", using: :nounzip
      sha256 "6883512ee40d6a79d171c86d25c966307b5d2302836ab6f636750eeba545790d"

      resource "release-signature" do
        url "https://releases.r5n.dev/waoch/v0.17.2/waoch-linux-arm64.tar.gz.minisig", using: :nounzip
        sha256 "bcb9a62f9a132009902cbd310162a27b15762784127535e7db7e46cb632eb2bb"
      end
    else
      url "https://releases.r5n.dev/waoch/v0.17.2/waoch-linux-x64.tar.gz", using: :nounzip
      sha256 "b072bb853feed93daf7c2de3ed47e8744086af87809b9fa35ee6127f8cf0fc73"

      resource "release-signature" do
        url "https://releases.r5n.dev/waoch/v0.17.2/waoch-linux-x64.tar.gz.minisig", using: :nounzip
        sha256 "9a596ba30f20b89345e5c77f436df30f63b785164b337241ac295a32d0bff0f3"
      end
    end
  end

  def install
    platform = "#{OS.mac? ? "darwin" : "linux"}-#{Hardware::CPU.arm? ? "arm64" : "x64"}"
    archive = buildpath/"waoch-#{platform}.tar.gz"
    # The release keys install.sh pins: a signature by any one of them
    # verifies, and minisign refuses a key whose id the signature does not name.
    release_keys = %w[
      RWS2NEa30Rmk0m4rvEJRhcel7J/TZhybn4Zof9yM3HGHqdpDR8c7sm+g
    ]
    # Homebrew checks both fixed SHA-256 pins before staging. nounzip keeps
    # the archive intact until its signature has also been verified.
    resource("release-signature").stage do
      verified = release_keys.any? do |key|
        quiet_system Formula["minisign"].opt_bin/"minisign", "-Vm", archive,
                     "-x", "waoch-#{platform}.tar.gz.minisig", "-P", key
      end
      odie "waoch-#{platform}.tar.gz is not signed by a pinned Waoch release key" unless verified
    end
    # Refuse links, special entries, escaping/duplicate paths and writable
    # metadata before tar can materialise any archive member.
    names = IO.popen(["tar", "-tzf", archive.to_s], &:read).lines.map(&:chomp).map { |name| name.sub(%r{/$}, "") }
    odie "unsafe release archive paths" unless $?.success? && names.length.between?(1, 4096) &&
      names.uniq.length == names.length && names.all? { |name|
        name.match?(%r{\A[A-Za-z0-9_+./-]+\z}) && !name.start_with?("/") &&
          name.split("/", -1).none? { |part| ["", ".", ".."].include?(part) }
      }
    entries = IO.popen(["tar", "-tvzf", archive.to_s], &:read).lines
    odie "unsafe release archive metadata" unless $?.success? && entries.length == names.length && entries.all? { |line|
      mode = line[0, 10]
      mode.match?(%r{\A[-d][rwx-]{9}\z}) && mode[5] != "w" && mode[8] != "w"
    }
    # The multicall-3 archive carries one executable, bin/waoch, which runs
    # the terminal app as waoch and the daemon as waoch-api; this formula
    # installs it as waoch and makes waoch-api, below. Beside it bin/ holds only
    # the Touch ID helper: any other member is not this release's.
    names.select { |name| name.start_with?("bin/") }.each do |name|
      odie "the multicall-3 archive must not carry #{name}" unless
        %w[bin/waoch bin/waoch-touchid bin/WaochTouchID.app].include?(name) ||
        name.start_with?("bin/WaochTouchID.app/")
    end
    system "tar", "-xzpf", archive

    safe_entry = lambda do |path|
      stat = File.lstat(path)
      odie "unsafe installation entry: #{path}" unless (stat.file? || stat.directory?) &&
        [0, Process.uid].include?(stat.uid) && (stat.mode & 07022).zero? &&
        (!stat.file? || stat.nlink == 1)
    end
    safe_directory_path = lambda do |path, boundary = nil|
      path = Pathname.new(File.expand_path(path))
      boundary = Pathname.new(File.expand_path(boundary)) unless boundary.nil?
      odie "installation path outside Cellar prefix" unless boundary.nil? || path.ascend.include?(boundary)
      # Homebrew owns the Cellar ancestry, which may deliberately be writable by
      # its admin group. Our strict custody begins at this version's prefix.
      starts = boundary.nil? ? [path, path.exist? ? path.realpath : path] : [path]
      starts.each do |start|
        cursor = start
        loop do
          if cursor.symlink?
            odie "symlinked installation directory: #{cursor}" unless
              ["/var", "/tmp", "/etc"].include?(cursor.to_s) && cursor.lstat.uid.zero?
          elsif cursor.exist?
            stat = cursor.lstat
            odie "unsafe installation directory: #{cursor}" unless stat.directory? &&
              [0, Process.uid].include?(stat.uid) && ((stat.mode & 022).zero? ||
                (cursor != start && stat.uid.zero? && (stat.mode & 01000) != 0))
          end
          break if cursor.root? || cursor == boundary
          cursor = cursor.parent
        end
      end
    end
    safe_directory_path.call(buildpath/"bin")
    safe_directory_path.call(bin, prefix)
    safe_directory_path.call(pkgshare, prefix)
    %w[bin/waoch LICENSE RELEASE-IDENTITY.json].each do |path|
      safe_entry.call(path)
      odie "release member is not a regular file: #{path}" unless File.file?(path)
    end
    # The signed manifest names the layout (scripts/releaseArtifactIdentity.ts):
    # exactly one entry, and the one this release was built with.
    layouts = File.readlines("RELEASE-IDENTITY.json").grep(/"layout"/)
    odie "release archive does not name the multicall-3 layout" unless layouts.length == 1 &&
      layouts.first.match?(%r{\A\s*"layout"\s*:\s*"multicall-3",?\s*\z})
    require "find"
    odie "release notices are not a directory" unless File.directory?("THIRD-PARTY-NOTICES")
    Find.find("THIRD-PARTY-NOTICES") { |path| safe_entry.call(path) }
    bundle = "bin/WaochTouchID.app"
    raw = "bin/waoch-touchid"
    if File.exist?(bundle)
      odie "conflicting Touch ID helper layouts" if File.exist?(raw)
      odie "Touch ID bundle is only supported on macOS" unless OS.mac?
      count = 0
      Find.find(bundle) do |path|
        count += 1
        odie "Touch ID bundle is too large" if count > 32
        safe_entry.call(path)
      end
      %w[Contents/Info.plist Contents/embedded.provisionprofile Contents/MacOS/waoch-touchid].each do |name|
        odie "Touch ID bundle is incomplete" unless File.file?("#{bundle}/#{name}") && File.size?("#{bundle}/#{name}")
      end
      odie "Touch ID helper is not executable" unless File.executable?("#{bundle}/Contents/MacOS/waoch-touchid")
    elsif File.exist?(raw)
      safe_entry.call(raw)
      odie "raw Touch ID helper is not a file" unless File.file?(raw)
    end
    # Homebrew owns the fresh versioned Cellar prefix and its upgrade rollback.
    # Refuse pre-existing targets; never write through an entry from another layout.
    [bin/"waoch", bin/"waoch-api", bin/"waoch-touchid", bin/"WaochTouchID.app",
     pkgshare/"LICENSE", pkgshare/"RELEASE-IDENTITY.json", pkgshare/"THIRD-PARTY-NOTICES"].each do |path|
      odie "installation target already exists: #{path}" if path.exist? || path.symlink?
    end
    bin.install "bin/waoch"
    # waoch-api runs the daemon role: the same file under another name, a hard
    # link in this version's Cellar prefix. Never a symlink: it would resolve
    # to waoch.
    FileUtils.ln bin/"waoch", bin/"waoch-api"
    waoch = File.lstat(bin/"waoch")
    link = File.lstat(bin/"waoch-api")
    odie "bin/waoch-api is not the formula's hard link to bin/waoch" unless waoch.file? && link.file? &&
      [link.dev, link.ino, link.nlink] == [waoch.dev, waoch.ino, 2]
    if File.exist?(bundle)
      # Move the complete signed app next to the real Cellar executable. Do not
      # re-sign, flatten or chmod its resources or embedded provisioning profile.
      bin.install "bin/WaochTouchID.app"
    elsif File.exist?(raw)
      bin.install "bin/waoch-touchid"
    end
    pkgshare.install "LICENSE"
    pkgshare.install "RELEASE-IDENTITY.json"
    pkgshare.install "THIRD-PARTY-NOTICES"
  end

  # The service runs the daemon as waoch-api (homebrew.mxcl.waoch on macOS,
  # homebrew.waoch on Linux).
  service do
    run [opt_bin/"waoch-api"]
    keep_alive true
    log_path var/"log/waoch-api.log"
    error_log_path var/"log/waoch-api.log"
  end

  test do
    # Each name prints itself, so each line also shows it reached its role.
    %w[waoch waoch-api].each do |name|
      assert_match "#{name} #{version}", shell_output("#{bin}/#{name} --version")
      assert_equal [File.lstat(bin/"waoch").ino, 2], [File.lstat(bin/name).ino, File.lstat(bin/name).nlink]
    end
  end
end
