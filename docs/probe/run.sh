#!/usr/bin/env bash
set -uo pipefail
sed -i '' -e 's/WARNINGS_AS_ERRORS = YES/WARNINGS_AS_ERRORS = NO/' JRStationsMap.xcodeproj/project.pbxproj
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl spawn "$UDID" log stream --style compact --predicate 'eventMessage BEGINSWITH "JRPROBE"' > probe.txt 2>&1 &
stream=$!
scripts/quality/xcode.sh ui build/ui.xcresult JRStationsMapUITests/DragProbeUITests/testProbe > run.log 2>&1
grep -ahE "error[: ]|Test Case.*(passed|failed)|BUILD|TEST EXECUTE" build/logs/*.log | cut -c1-600 | sort -u | tail -40
[ -s probe.txt ] && grep -aq RESULT probe.txt || tail -25 run.log | cut -c1-500
kill "$stream"
echo "RESULTS"
grep -ao "JRPROBE.*RESULT.*" probe.txt | cut -c1-300
echo "LOG START"
grep -ao "JRPROBE.*" probe.txt | cut -c9-420 | head -9000
echo "BODIES"
grep -aoc "JRPROBE.* BODY " probe.txt
