#!/bin/bash
# Temporary. What alpha.3 does when Homebrew replaces it without quitting it.
set -uo pipefail
tap=$(brew --repository r5n-labs/tap)
app=/Applications/Hestia.app
support="$HOME/Library/Application Support/dev.r5n.hestia"
limit() { perl -e "alarm shift; exec @ARGV" "$@"; }
say() { echo; echo "=== [$(date +%T)] $*"; }
look() {
  ps -axo pid=,ppid=,comm= | grep -E 'Hestia\.app|hestiad'
  limit 30 hestia doctor --no-color | grep -E '^.. +Service' -A1
}
brew install --cask r5n-labs/tap/hestia > /dev/null
xattr -dr com.apple.quarantine "$app"
mkdir -p -m 700 "$support"
touch "$support/greeted"
limit 60 open "$app"
sleep 10
say "before"
look
sed -i '' -e 's/version "0.1.0-alpha.3"/version "0.1.0-alpha.4"/' \
  -e 's/Hestia-#{version}-/Hestia-0.1.0-alpha.3-/' "$tap/Casks/hestia.rb"
say "brew upgrade --no-quit"
limit 200 brew upgrade --cask --no-quit r5n-labs/tap/hestia
for s in 2 10 15 30; do
  sleep "$s"
  say "$s s later"
  look
done
say "quit it"
osascript -e 'quit app id "dev.r5n.hestia"'
echo "ends with $?"
sleep 4
look
say "open it"
limit 60 open "$app"
echo "ends with $?"
sleep 8
look
exit 0
