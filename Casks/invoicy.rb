# frozen_string_literal: true

cask "invoicy" do
  version "0.15.0"
  sha256 "4936ac3e5bc5b0a39d26a1a4a9fcd61e171d0b8a9efd747a4763b5afba9c9e23"

  url "https://releases.r5n.dev/invoicy/Invoicy-#{version}-macos-arm64.dmg"
  name "Invoicy"
  desc "Local-first invoicing for Polish sole proprietors"
  homepage "https://r5n.dev/"

  livecheck do
    url "https://releases.r5n.dev/invoicy/blood-stable-macos-arm64.json"
    strategy :json do |json|
      json["version"]
    end
  end

  depends_on arch: :arm64
  depends_on macos: :sequoia

  app "Invoicy.app"

  uninstall quit: "dev.r5n.invoicy"

  zap trash: "~/Library/Preferences/dev.r5n.invoicy.plist"

  caveats <<~EOS
    Your invoices, the key that opens them and the snapshots lie in
      ~/Library/Application Support/dev.r5n.invoicy
    Homebrew leaves that folder alone, also with --zap.

    If 0.14.0 is still open, quit it yourself before you start this version.

    0.13 and 0.14.0 kept their data in the folder they were started from, and
    nothing at all when opened from Finder. This version doesn't look there.
    To go on with such data, start it this way every time:
      INVOICY_BLOOD_DB=/that/folder/invoicy-blood.db /Applications/Invoicy.app/Contents/MacOS/Invoicy
    The first start changes that database, after a snapshot of it in the folder
    snapshots beside it. Don't use the changed one with 0.14.0 any more.
    Data of 0.12 or older can't be read. It stays where it is, untouched.

    0.13 and 0.14.0 wrote wrong figures and invented data into the JPK_V7M.
    Don't send their files. One that the tax office already has must be
    corrected within 14 days of the day you notice the error.
  EOS
end
