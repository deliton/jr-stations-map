#!/usr/bin/env bash
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

base_sha="${BASE_SHA-$(git merge-base "${BASE:-origin/main}" HEAD)}"
summary="${GITHUB_STEP_SUMMARY:-/dev/null}"
output=build/android
mkdir -p "$output"

python3 scripts/quality/kotlin_comments.py
(cd apps/android && ./gradlew --console=plain spotlessCheck)
(cd apps/android && ./gradlew --console=plain --continue \
    assembleDebug lintDebug verifyRoborazziDebug koverXmlReportChecked)
python3 scripts/quality/kover_report.py \
    --report apps/android/build/reports/kover/reportChecked.xml --out "$output/coverage.json"

: > "$output/changed.txt"
if [ -n "$base_sha" ]; then
    git diff --name-only --diff-filter=AM "$base_sha...HEAD" > "$output/changed.txt"
fi
python3 scripts/quality/coverage_gate.py check --current "$output/coverage.json" \
    --changed-files "$output/changed.txt" --summary "$summary"
