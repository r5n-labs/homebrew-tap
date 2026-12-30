#!/bin/bash
# Temporary. What people see when Homebrew replaces Hestia without quitting it, and whether "quit it and open it
# yourself" is enough then.
set -uo pipefail
tap=$(brew --repository r5n-labs/tap); app=/Applications/Hestia.app
limit() { perl -e "alarm shift; exec @ARGV" "$@"; }
say() { echo; echo "=== [$(date +%T)] $*"; }
look() {
  ps -axo pid=,ppid=,comm= | grep -E 'Hestia\.app|hestiad'
  limit 30 hestia --version; limit 30 hestia doctor --no-color | grep -E '^.. +(Service|Database|Open at login)' -A1
}
git -C "$tap" show b0ed438:Casks/hestia.rb > "$tap/Casks/hestia.rb"; brew install --cask r5n-labs/tap/hestia > /dev/null
xattr -dr com.apple.quarantine "$app"
mkdir -p -m 700 "$HOME/Library/Application Support/dev.r5n.hestia"; touch "$HOME/Library/Application Support/dev.r5n.hestia/greeted"
limit 60 open "$app"; sleep 10; hestia ignore "$HOME/Music"; say "before"; look
git -C "$tap" show 87b36b3:Casks/hestia.rb > "$tap/Casks/hestia.rb"
say "brew upgrade --no-quit"; limit 200 brew upgrade --cask --no-quit r5n-labs/tap/hestia 2>&1 | sed '/Caveats/,$d'
for s in 2 10 15 30; do sleep $s; say "$s s later"; look; done
say "quit it"; osascript -e 'quit app id "dev.r5n.hestia"'; echo "ends with $?"; sleep 4; look
say "open it"; limit 60 open "$app"; echo "ends with $?"; sleep 8; look; hestia ignore
say "crash reports"; ls "$HOME/Library/Logs/DiagnosticReports" | grep -i hestia
exit 0
