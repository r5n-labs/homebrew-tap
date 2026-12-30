#!/bin/bash
# Temporary. Prints the processes of Hestia, its jobs in launchd, the version in /Applications and the windows
# that ask for a permission, with the time, whenever one of them has changed.
# usage: watch.sh FILE-THAT-ENDS-IT
last=""
while [[ ! -e "$1" ]]; do
  now=$(
    ps -axo pid=,ppid=,command= | grep -E 'Hestia\.app/Contents|/hestiad|HestiaApp' | grep -vE 'grep|watch\.sh' | sed 's/^/    process  /'
    launchctl list | grep -i hestia | sed 's/^/    launchd  /'
    v=$(defaults read /Applications/Hestia.app/Contents/Info CFBundleShortVersionString 2>/dev/null || echo none)
    b=$(defaults read /Applications/Hestia.app/Contents/Info CFBundleVersion 2>/dev/null || echo none)
    echo "    on disk  $v (build $b)"
    pgrep -fl 'UserNotificationCenter|CoreServicesUIAgent|osascript' | cut -c1-110 | sed 's/^/    dialog?  /'
  )
  if [[ "$now" != "$last" ]]; then
    echo "[$(perl -MTime::HiRes=time -MPOSIX=strftime -e '$t=time; printf "%s.%01d", strftime("%H:%M:%S",localtime($t)), ($t-int($t))*10')]"
    echo "$now"
    last=$now
  fi
  sleep 0.25
done
