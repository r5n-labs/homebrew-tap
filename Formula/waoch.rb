require "English"

class Waoch < Formula
  desc "Self-custody crypto wallet for the terminal"
  homepage "https://waoch.com"
  version "0.19.0"
  license "FSL-1.1-ALv2"

  depends_on "minisign" => :build
  on_macos do
    if Hardware::CPU.arm?
      url "https://releases.r5n.dev/waoch/v0.19.0/waoch-darwin-arm64.tar.gz", using: :nounzip
      sha256 "e0e4de53c48c60af432d345fbf7bddbfdd90fdd705ae1c4ef21b33155b173b9d"

      resource "release-signature" do
        url "https://releases.r5n.dev/waoch/v0.19.0/waoch-darwin-arm64.tar.gz.minisig", using: :nounzip
        sha256 "bd650ff4100d00e95cc8d9eb1fdbc61f673ef4f07c97154e258f23cb1ba632c0"
      end
    else
      url "https://releases.r5n.dev/waoch/v0.19.0/waoch-darwin-x64.tar.gz", using: :nounzip
      sha256 "7604ab32d8011e8f255f23ef26f64afbf3d637de120f336f931aae5616de14f2"

      resource "release-signature" do
        url "https://releases.r5n.dev/waoch/v0.19.0/waoch-darwin-x64.tar.gz.minisig", using: :nounzip
        sha256 "740a4cd40558e3baf64160ff26e9c54ccf160165613181e83efbbc982958cff0"
      end
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://releases.r5n.dev/waoch/v0.19.0/waoch-linux-arm64.tar.gz", using: :nounzip
      sha256 "ce311972361234882894193b958ba2e38b8521746725db77bc21fade16d98b8f"

      resource "release-signature" do
        url "https://releases.r5n.dev/waoch/v0.19.0/waoch-linux-arm64.tar.gz.minisig", using: :nounzip
        sha256 "66018de9351c2a599050a499e89d5eda97d2cb5f0d9b8f43e6ea8c939958b8e7"
      end
    else
      url "https://releases.r5n.dev/waoch/v0.19.0/waoch-linux-x64.tar.gz", using: :nounzip
      sha256 "adbb2299567fb98b5f3a50ad7f72b2bdd1d2de0915c47e1bb3d4bb4a95c8834a"

      resource "release-signature" do
        url "https://releases.r5n.dev/waoch/v0.19.0/waoch-linux-x64.tar.gz.minisig", using: :nounzip
        sha256 "d565d2a7f969efd8905fa3f8a327bce42bda00f9983197f709ee4c1b5ce21ce3"
      end
    end
  end

  # Preserve the release app through Homebrew's post-install cleaner too.
  skip_clean "bin/WaochTouchID.app"

  def install
    # Homebrew creates this version's prefix under the user's umask, so 002,
    # common on Linux, leaves it group-writable. Take that write access away
    # from our own directory first; every check below still has to pass.
    File.umask(0022)
    prefix.chmod 0755 if prefix.directory? && !prefix.symlink? && prefix.owned?

    os = OS.mac? ? "darwin" : "linux"
    arch = Hardware::CPU.arm? ? "arm64" : "x64"
    platform = "#{os}-#{arch}"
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
        quiet_system formula_opt_bin("minisign")/"minisign", "-Vm", archive,
                     "-x", "waoch-#{platform}.tar.gz.minisig", "-P", key
      end
      odie "waoch-#{platform}.tar.gz is not signed by a pinned Waoch release key" unless verified
    end
    # Refuse links, special entries, escaping/duplicate paths and writable
    # metadata before tar can materialise any archive member.
    names = IO.popen(["tar", "-tzf", archive.to_s], &:read).lines.map(&:chomp).map { |name| name.sub(%r{/$}, "") }
    listed = $CHILD_STATUS.success?
    safe_names = names.all? do |name|
      name.match?(%r{\A[A-Za-z0-9_+./-]+\z}) && !name.start_with?("/") &&
        !name.split("/", -1).intersect?(["", ".", ".."])
    end
    if !listed || !names.length.between?(1, 4096) || names.uniq.length != names.length || !safe_names
      odie "unsafe release archive paths"
    end
    entries = IO.popen(["tar", "-tvzf", archive.to_s], &:read).lines
    listed = $CHILD_STATUS.success?
    safe_modes = entries.all? do |line|
      mode = line[0, 10]
      mode.match?(/\A[-d][rwx-]{9}\z/) && mode[5] != "w" && mode[8] != "w"
    end
    odie "unsafe release archive metadata" if !listed || entries.length != names.length || !safe_modes
    # The multicall-3 archive carries one executable, bin/waoch, which runs
    # the terminal app as waoch and the daemon as waoch-api; this formula
    # installs it as waoch and makes waoch-api, below. Beside it bin/ holds only
    # the Touch ID helper: any other member is not this release's.
    names.select { |name| name.start_with?("bin/") }.each do |name|
      next if %w[bin/waoch bin/waoch-touchid bin/WaochTouchID.app].include?(name)
      next if name.start_with?("bin/WaochTouchID.app/")

      odie "the multicall-3 archive must not carry #{name}"
    end
    system "tar", "-xzpf", archive

    safe_entry = lambda do |path|
      stat = File.lstat(path)
      owned = [0, Process.uid].include?(stat.uid)
      plain = stat.directory? || (stat.file? && stat.nlink == 1)
      odie "unsafe installation entry: #{path}" if !owned || !plain || stat.mode.anybits?(07022)
    end
    safe_directory_path = lambda do |path, boundary = nil|
      path = Pathname.new(File.expand_path(path))
      boundary = Pathname.new(File.expand_path(boundary)) unless boundary.nil?
      contained = boundary.nil? || path.ascend.include?(boundary)
      odie "installation path outside Cellar prefix" unless contained
      # Homebrew owns the Cellar ancestry, which may deliberately be writable by
      # its admin group. Our strict custody begins at this version's prefix.
      starts = [path]
      starts << path.realpath if boundary.nil? && path.exist?
      starts.each do |start|
        cursor = start
        loop do
          if cursor.symlink?
            system_link = ["/var", "/tmp", "/etc"].include?(cursor.to_s) && cursor.lstat.uid.zero?
            odie "symlinked installation directory: #{cursor}" unless system_link
          elsif cursor.exist?
            stat = cursor.lstat
            owned = [0, Process.uid].include?(stat.uid)
            # Others may write only to root's sticky ancestors, such as /private/tmp.
            sticky_ancestor = cursor != start && stat.uid.zero? && stat.mode.anybits?(01000)
            guarded = stat.mode.nobits?(022) || sticky_ancestor
            odie "unsafe installation directory: #{cursor}" if !stat.directory? || !owned || !guarded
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
    named = layouts.length == 1 && layouts.first.match?(/\A\s*"layout"\s*:\s*"multicall-3",?\s*\z/)
    odie "release archive does not name the multicall-3 layout" unless named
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
        member = "#{bundle}/#{name}"
        odie "Touch ID bundle is incomplete" if !File.file?(member) || !File.size?(member)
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
    ln bin/"waoch", bin/"waoch-api"
    waoch = File.lstat(bin/"waoch")
    link = File.lstat(bin/"waoch-api")
    linked = waoch.file? && link.file? && [link.dev, link.ino, link.nlink] == [waoch.dev, waoch.ino, 2]
    odie "bin/waoch-api is not the formula's hard link to bin/waoch" unless linked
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

  def caveats
    <<~EOS
      Run waoch: its first start offers to run the daemon in the background
      at login, through brew services. The terminal app and the daemon must
      run the same version, so restart the daemon after each upgrade:
        brew services restart waoch
    EOS
  end

  test do
    # Each name prints itself, so each line also shows it reached its role.
    %w[waoch waoch-api].each do |name|
      assert_match "#{name} #{version}", shell_output("#{bin}/#{name} --version")
      assert_equal [File.lstat(bin/"waoch").ino, 2], [File.lstat(bin/name).ino, File.lstat(bin/name).nlink]
    end
  end
end
