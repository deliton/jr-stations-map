#!/usr/bin/env bash
set -uo pipefail
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl spawn "$UDID" log stream --style compact --predicate 'eventMessage BEGINSWITH "JRPROBE"' > probe.txt 2>&1 &
stream=$!
T=JRStationsMapUITests
scripts/quality/xcode.sh ui "build/ui.xcresult" $T/LocationUITests/testProbe > run.log 2>&1
grep -aE "error|✔|✖|passed|failed" run.log | cut -c1-1500 | tail -8
kill "$stream"
echo "LOG START"
sed -E 's/^[0-9-]+ //; s/ (Df|I|E|Db) .*JRPROBE/ /' probe.txt | xcrun swift-demangle --simplified | grep RESULT | cut -c1-300
