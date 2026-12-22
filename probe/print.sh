#!/bin/bash
set -u
mkdir -p build/small
if [ -f build/pictures/manifest.json ]; then
  python3 - <<'P'
import json, shutil
for test in json.load(open("build/pictures/manifest.json")):
    for one in test["attachments"]:
        name = one["suggestedHumanReadableName"].split("_0_")[0]
        shutil.copy("build/pictures/" + one["exportedFileName"], f"build/small/app-{name}.png")
P
fi
grep -h "PROBE " build/logs/*.log | sort -u | sed "s/^/FRAMES /"
for file in build/small/*.png; do
  name="$(basename "$file" .png)"
  sips -Z 1700 -s format jpeg -s formatOptions 80 "$file" --out "build/small/$name.jpg" >/dev/null
  base64 -i "build/small/$name.jpg" | fold -w 4000 | sed "s/^/PICTURE $name /"
  echo
done
