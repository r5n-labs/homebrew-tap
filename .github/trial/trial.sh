#!/bin/bash
# Temporary. What `brew upgrade` does to Hestia while it runs, on a throwaway Mac.
# usage: trial.sh FROM TO LOGIN WINDOW
set -uo pipefail
from=$1 to=$2 login=$3 window=$4
here=$(cd "$(dirname "$0")" && pwd)
tap=$(brew --repository r5n-labs/tap)
app=/Applications/Hestia.app
data="$HOME/Library/Application Support/dev.r5n.hestia"
T=${RUNNER_TEMP:-/tmp}
say() { echo; echo "=== [$(date +%T)] $*"; }
cask() {
  case $1 in
    alpha.1) git -C "$tap" show b0ed438:Casks/hestia.rb ;;
    alpha.3) git -C "$tap" show 87b36b3:Casks/hestia.rb ;;
    pretended) git -C "$tap" show 87b36b3:Casks/hestia.rb |
      sed -e 's/version "0.1.0-alpha.3"/version "0.1.0-alpha.4"/' -e 's/Hestia-#{version}-/Hestia-0.1.0-alpha.3-/' ;;
  esac > "$tap/Casks/hestia.rb"
  grep -E '^  (version|url|sha256)' "$tap/Casks/hestia.rb"
}
procs() { ps -axo pid=,ppid=,lstart=,command= | grep -E 'Hestia\.app/Contents|hestiad' | grep -v grep; }
facts() {
  echo "--- processes"; procs
  echo "--- launchd"; launchctl list | grep -i hestia
  echo "--- which program each process really is"
  for p in $(pgrep -f 'Hestia\.app/Contents'); do lsof -a -p "$p" -d txt -Fn 2>/dev/null | grep '^n.*[Hh]estia' | head -1 | sed "s/^/$p /"; done
  echo "--- hestia --version"; hestia --version
  echo "--- hestia level"; hestia level --no-color | head -20
  echo "--- hestia ignore"; hestia ignore --no-color
  echo "--- hestia history"; hestia history --no-color
  echo "--- hestia login"; hestia login --no-color
  echo "--- hestia doctor"; hestia doctor --no-color
  echo "--- data"; ls -la "$data"
  echo "--- app"; ls -ld "$app"; xattr -l "$app" | head; ls -la "$(brew --prefix)/Caskroom/hestia"
}

say "this Mac"
sw_vers; brew --version; csrutil status; spctl --status; who; echo "UID $UID"
say "install $from"
cask "$from"; brew install --cask r5n-labs/tap/hestia; xattr -l "$app"

say "open it"
open "$app"; sleep 12
[[ $login == yes ]] && { say "hestia login on"; hestia login on; echo "ends with $?"; sleep 6; }
[[ $window == yes ]] && { say "hestia open"; hestia open; echo "ends with $?"; sleep 4; }

say "write some data"
mkdir -p "$HOME/trial/shop/node_modules/x" "$HOME/trial/keep"
echo '{"name":"shop","dependencies":{"x":"1"}}' > "$HOME/trial/shop/package.json"
head -c 3000000 /dev/zero > "$HOME/trial/shop/node_modules/x/big"
find "$HOME/trial" -exec touch -t 202601010000 {} +
hestia level clean_logs show; hestia ignore "$HOME/trial/keep"
hestia purge "$HOME/trial" --trash --yes
say "before the upgrade"; facts
cp -p "$data/config.toml" "$T/config.before" 2>/dev/null

say "brew upgrade to $to"
cask "$to"
rm -f "$T/stop"; "$here/watch.sh" "$T/stop" > "$T/watch.log" 2>&1 &
watcher=$!
sleep 1
started=$(date +%s); start_time=$(date '+%Y-%m-%d %H:%M:%S')
brew upgrade --cask r5n-labs/tap/hestia 2>&1 | perl -MPOSIX=strftime -ne 'BEGIN{$|=1} print strftime("[%H:%M:%S] ",localtime), $_'
echo "brew ends with ${PIPESTATUS[0]} after $(( $(date +%s) - started )) s"
sleep 25
touch "$T/stop"; wait "$watcher"
say "second by second"; cat "$T/watch.log"
say "after the upgrade"; facts
cmp "$T/config.before" "$data/config.toml" && echo "config.toml is the same"
say "windows on the screen"
osascript -l JavaScript -e 'ObjC.import("CoreGraphics"); ObjC.import("Foundation");
  var l = ObjC.deepUnwrap(ObjC.castRefToObject($.CGWindowListCopyWindowInfo(1, 0)));
  l.map(function (w) { return w.kCGWindowOwnerName + " | " + (w.kCGWindowName || "") + " | layer " + w.kCGWindowLayer + " | " + w.kCGWindowBounds.Width + "x" + w.kCGWindowBounds.Height }).join("\n")'
say "what macOS says about permissions"
log show --start "$start_time" --style compact --predicate 'subsystem == "com.apple.TCC" AND (eventMessage CONTAINS "r5n" OR eventMessage CONTAINS "AppleEvents")' 2>/dev/null | cut -c1-420 | tail -40
say "Hestia's own log"; for f in "$HOME/Library/Logs/dev.r5n.hestia/"*; do echo "--- $f"; tail -40 "$f"; done
say "crash reports"; ls "$HOME/Library/Logs/DiagnosticReports" 2>/dev/null | grep -i hestia
exit 0
