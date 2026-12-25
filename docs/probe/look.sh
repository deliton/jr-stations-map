#!/usr/bin/env bash
set -uo pipefail
swiftc -O docs/probe/look.swift -o look
i=0
for id in $ARTIFACTS; do
  i=$((i + 1))
  curl -sfL -H "Authorization: Bearer $GH_TOKEN" "https://api.github.com/repos/$GITHUB_REPOSITORY/actions/artifacts/$id/zip" -o a.zip || { echo "no $id"; continue; }
  mkdir -p "r$i.xcresult" && unzip -q -o a.zip -d "r$i.xcresult" && rm a.zip
  echo "ARTIFACT $id"
  xcrun xcresulttool get test-results summary --path "r$i.xcresult" --compact > s.json
  python3 - <<'P'
import json
s=json.load(open('s.json'))
for f in s.get('testFailures',[]):
    print('FAILED',f.get('testIdentifierString'),'|',f.get('failureText','')[:300])
ids=sorted({f.get('testIdentifierString') for f in s.get('testFailures',[])})
open('ids.txt','w').write('\n'.join(ids)+('\n' if ids else ''))
P
  while read -r test; do
    [[ "$test" == LocationUITests* || "$test" == *Map* || "$test" == *Station* ]] || continue
    echo "TEST $test"
    xcrun xcresulttool get test-results activities --path "r$i.xcresult" --test-id "$test" --compact > act.json
    python3 - <<'P'
import json
d=json.load(open('act.json'))
def walk(n,depth):
    for a in n:
        print('ACT',round(a.get('startTime',0),2),'  '*depth+a.get('title','')[:170])
        if depth<3: walk(a.get('childActivities',[]),depth+1)
for r in d.get('testRuns',[]):
    print('RUN',r.get('device',{}).get('deviceName'),r.get('device',{}).get('osVersion'))
    walk(r.get('activities',[]),0)
P
    rm -rf out; xcrun xcresulttool export attachments --path "r$i.xcresult" --output-path out --test-id "$test"
    python3 - <<'P'
import json
for t in json.load(open('out/manifest.json')):
    for a in t.get('attachments',[]):
        print('ATT',a.get('exportedFileName'),a.get('suggestedHumanReadableName'),a.get('timestamp'),a.get('isAssociatedWithFailure'))
P
    for v in out/*.mp4 out/*.mov; do [ -f "$v" ] && ./look "$v"; done
  done < ids.txt
done
