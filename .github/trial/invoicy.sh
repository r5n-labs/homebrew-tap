#!/bin/bash
# Temporary. Invoicy, had its cask told Homebrew to quit it.
set -uo pipefail
tap=$(brew --repository r5n-labs/tap)
app=/Applications/Invoicy.app
with_quit() {
  git -C "$tap" show "$1:Casks/invoicy.rb" |
    perl -pe 's/^  app "Invoicy.app"$/  app "Invoicy.app"\n\n  uninstall quit: "dev.r5n.invoicy"/' > "$tap/Casks/invoicy.rb"
}
with_quit 1bc5603
brew install --cask r5n-labs/tap/invoicy
xattr -dr com.apple.quarantine "$app"
open "$app"
sleep 10
ps -axo pid=,ppid=,comm= | grep -F "$app"
with_quit cf4b483
date +%T
brew upgrade --cask r5n-labs/tap/invoicy
date +%T
sleep 10
ps -axo pid=,ppid=,comm= | grep -F "$app"
exit 0
