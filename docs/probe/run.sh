#!/usr/bin/env bash
set -uo pipefail
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl spawn "$UDID" log stream --style compact --predicate 'eventMessage BEGINSWITH "JRPROBE"' > probe.txt 2>&1 &
stream=$!
T=JRStationsMapUITests
for k in 1 2 3 4; do
    echo "JRPROBE round $k" >> probe.txt
    scripts/quality/xcode.sh ui "build/ui$k.xcresult" $T/LocationUITests/testSeveralDragsAndPinchesChangeNoSelectionAndMoveNoCamera $T/MapPlacesUITests/testDraggingAndPinchingFromAStationMoveTheMapAndKeepTheChoice > "run$k.log" 2>&1
    grep -aE "error|✔|✖|passed|failed" "run$k.log" | cut -c1-1500 | tail -8
done
kill "$stream"
echo "LOG START"
sed -E 's/^[0-9-]+ //; s/ (Df|I|E|Db) .*JRPROBE/ /' probe.txt | awk '/camera [0-9]/{n++; if (n%8) next} {print}' | cut -c1-900
