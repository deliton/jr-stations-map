#!/usr/bin/env bash
set -uo pipefail
app="$(find build/DerivedData/Build/Products -maxdepth 2 -name JRStationsMap.app | head -1)"
id=com.delitonjunior.JRStationsMap
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl ui "$UDID" appearance dark
xcrun simctl install "$UDID" "$app"
sysctl -n hw.ncpu machdep.cpu.brand_string
sleep 60
busy() { ps -A -o pid=,time=,comm= ; }
for mode in base nothing nolayer still nomask nowind noglow nopulse fps30 base; do
    xcrun simctl terminate "$UDID" "$id" 2>/dev/null
    SIMCTL_CHILD_PROBE=$mode xcrun simctl launch "$UDID" "$id" -AppleLanguages "(en)" -AppleLocale en_US -skipSplash -onboarding.locationChosen YES >/dev/null
    sleep 15
    busy > a.txt; sleep 8; busy > b.txt
    python3 docs/probe/diff.py "$mode" 8
    for k in 1 2 3 4; do xcrun simctl io "$UDID" screenshot "s$k.png" >/dev/null 2>&1; md5 -q "s$k.png" | cut -c1-8; done | tr '\n' ' '
    echo
    if [ "$mode" = base ] || [ "$mode" = still ]; then
        sips -Z 900 -s format jpeg -s formatOptions 60 s1.png --out s.jpg >/dev/null
        echo "PICTURE $mode $(base64 -i s.jpg | tr -d '\n')"
    fi
done
