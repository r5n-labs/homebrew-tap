# frozen_string_literal: true

cask "invoicy" do
  version "0.14.0"
  sha256 "bde1b290474eaaef7e4b2f4ba27ae27141134423e8dfd953f3c9046ace02fae6"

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
  depends_on macos: :ventura

  app "Invoicy.app"

  zap trash: [
    "~/Library/Application Support/dev.r5n.invoicy",
    "~/Library/Preferences/dev.r5n.invoicy.plist",
  ]
end
