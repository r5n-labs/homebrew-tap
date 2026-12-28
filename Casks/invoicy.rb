# frozen_string_literal: true

cask "invoicy" do
  version "0.13.0"
  sha256 "7c3d6f5e51bab99a30080a9ea2a0420cbe220094383695ea1276263cb9730f12"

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
