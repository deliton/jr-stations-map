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
for file in build/shots/*.png; do cp "$file" "build/small/apple-$(basename "$file")"; done
[ -f build/shots/frames.json ] && echo "FRAMES $(cat build/shots/frames.json)"
for file in build/small/*.png; do
  name="$(basename "$file" .png)"
  sips -Z 1400 -s format jpeg -s formatOptions 70 "$file" --out "build/small/$name.jpg" >/dev/null
  base64 -i "build/small/$name.jpg" | fold -w 4000 | sed "s/^/PICTURE $name /"
  echo
done
