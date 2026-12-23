#!/usr/bin/env bash
set -uo pipefail
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl spawn booted log stream --style compact --predicate 'eventMessage BEGINSWITH "JRPROBE"' > probe.txt 2>&1 &
stream=$!
T=JRStationsMapUITests
scripts/quality/xcode.sh ui build/ui.xcresult $T/StallProbeUITests/testProbe > run.log 2>&1
grep -aE "error|✔|✖|passed|failed" run.log | cut -c1-600 | tail -12
kill "$stream"
echo "LOG START"
grep -ao "JRPROBE RESULT.*" probe.txt | cut -c1-300
echo "AGAIN"
scripts/quality/xcode.sh ui build/again.xcresult $T/LocationUITests $T/MapPlacesUITests $T/MapDensityUITests $T/SheetPullUITests $T/UserLocationDotUITests > again.log 2>&1
grep -aE "error|✔|✖|Executed" again.log | cut -c1-600
