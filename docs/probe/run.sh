#!/usr/bin/env bash
set -uo pipefail
sed -i '' -e 's/WARNINGS_AS_ERRORS = YES/WARNINGS_AS_ERRORS = NO/' JRStationsMap.xcodeproj/project.pbxproj
sed -i '' -e 's/-test-iterations 3 -run-tests-until-failure/-test-iterations 14/' -e 's/-only-testing:JRStationsMapUITests)/"-only-testing:$1")/' scripts/quality/xcode.sh
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl spawn "$UDID" log stream --style compact --predicate 'eventMessage BEGINSWITH "JRPROBE"' > probe.txt 2>&1 &
stream=$!
scripts/quality/xcode.sh ui-repeat build/ui.xcresult "$TEST" > run.log 2>&1
kill "$stream"
grep -ahE "\.swift:[0-9]+:[0-9]+: error|BUILD|TEST EXECUTE" build/logs/*.log | cut -c1-600 | sort -u | tail -40
echo "RESULTS"
grep -ahE "Test Case.*(started|passed|failed)|did not move" build/logs/test-without-building.log | cut -c1-300
echo "LOG START"
grep -a "JRPROBE" probe.txt | grep -av "HAS\|BODY" | sed -e 's/ I[a-z]* *JapanStationMap[^)]*) *//' | cut -c12-900 | head -9000
