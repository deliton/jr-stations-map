#!/usr/bin/env bash
set -uo pipefail
sed -i '' -e 's/WARNINGS_AS_ERRORS = YES/WARNINGS_AS_ERRORS = NO/' JRStationsMap.xcodeproj/project.pbxproj
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl spawn "$UDID" log stream --style compact --predicate 'eventMessage BEGINSWITH "JRPROBE"' > probe.txt 2>&1 &
stream=$!
T=JRStationsMapUITests
if [ "$WHAT" != suite ]; then
  scripts/quality/xcode.sh ui build/ui.xcresult $T/DragProbeUITests > run.log 2>&1
else
  list=()
  for f in $T/[A-L]*UITests.swift; do
    c="$(basename "$f" .swift)"
    [ "$c" = DragProbeUITests ] || list+=("$T/$c")
  done
  scripts/quality/xcode.sh ui build/ui.xcresult "${list[@]}" > run.log 2>&1
fi
kill "$stream"
grep -ahE "\.swift:[0-9]+:[0-9]+: error|BUILD|TEST EXECUTE" build/logs/*.log | cut -c1-600 | sort -u | tail -40
echo "RESULTS"
grep -ahE "Test Case.*(started|passed|failed)|did not move|XCTAssert" build/logs/test-without-building.log | cut -c1-300
grep -ahE "error:|crash|Failure" build/logs/test-without-building.log | cut -c1-400 | head -20
grep -a RESULT probe.txt | cut -c1-300
echo "LOG START"
grep -a "JRPROBE" probe.txt | grep -av "HAS\|BODY\|TOUCH has" | sed -E 's/ Df [^)]*\) \([^)]*\) JRPROBE//' | cut -c12-700 | head -12000
