#!/usr/bin/env bash
set -uo pipefail
swiftc -O docs/probe/frames.swift -o frames
fetch() {
  curl -sfL -H "Authorization: Bearer $GH_TOKEN" "https://api.github.com/repos/$GITHUB_REPOSITORY/actions/artifacts/$1/zip" -o a.zip
  rm -rf r.xcresult && mkdir r.xcresult && unzip -q -o a.zip -d r.xcresult && rm a.zip
}
show() {
  rm -rf out
  xcrun xcresulttool export attachments --path r.xcresult --output-path out --test-id "$1" >/dev/null
  echo "TEST $1"
  shift
  for v in out/*.mp4; do ./frames "$v" "$@"; done
  for e in $(python3 -c 'import json
for t in json.load(open("out/manifest.json")):
    for a in t["attachments"]:
        if "Synthesized" in a["suggestedHumanReadableName"]: print(a["exportedFileName"])'); do
    echo "EVENT $e"
    plutil -p "out/$e" 2>/dev/null | tr -d '\n' | tr -s ' ' | cut -c1-2500
    echo
  done
}
fetch 17749399219
show "LocationUITests/testOnlyATapSelectsAnotherStation()" 19 24 41 43 44 45 46 48
show "LocationUITests/testTheLocationButtonComesBackEveryTime()" 42 44 52 54 55 56 57
fetch 17748405262
show "LocationUITests/testTheLocationButtonComesBackEveryTime()" 54 66 71 72 73 75
