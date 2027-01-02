# frozen_string_literal: true

cask "hestia" do
  version "0.1.2"
  sha256 "bacc857018672e5f89d6d0fb87d2815b32d3005c7cb163bc6edae21f69b9091b"

  url "https://releases.r5n.dev/hestia/Hestia-#{version}-macos-arm64.dmg"
  name "Hestia"
  desc "Cleaner and resource monitor for developers"
  homepage "https://r5n.dev/hestia/"

  livecheck do
    url "https://releases.r5n.dev/hestia/latest-macos-arm64.json"
    strategy :json do |json|
      json["version"]
    end
  end

  depends_on arch: :arm64
  depends_on macos: :sequoia

  app "Hestia.app"
  binary "#{appdir}/Hestia.app/Contents/MacOS/hestia"

  uninstall launchctl: "dev.r5n.hestia.agent",
            quit:      "dev.r5n.hestia",
            signal:    ["TERM", "dev.r5n.hestia"]

  zap trash: [
    "~/Library/Application Support/dev.r5n.hestia",
    "~/Library/Logs/dev.r5n.hestia",
    "~/Library/Preferences/dev.r5n.hestia.plist",
  ]

  caveats <<~EOS
    Hestia comes without any warranty. Report problems to hestia@r5n.dev.

    Hestia sits in the menu bar and has no icon in the Dock.
    If "Open at login" is on, switch it off and on once after each upgrade:
      hestia login off && hestia login on

    Don't go back to an older version afterwards: it can't write to the newer
    database, and does nothing by itself.

    Before you uninstall, take Hestia out of the login items. Once it is gone,
    it can't do that any more:
      hestia login off

    `brew uninstall --zap hestia` also moves
    ~/Library/Application Support/dev.r5n.hestia to the Trash, with the archives
    of unsaved work from worktrees Hestia removed. Bring back first what you
    still need: `hestia history` lists what was removed, `hestia undo <ID>`
    brings it back.
  EOS
end
