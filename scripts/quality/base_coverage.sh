#!/usr/bin/env bash
set -euo pipefail

[ $# -eq 2 ] || { echo "usage: $0 BASE_SHA OUTPUT_JSON" >&2; exit 2; }
base_sha="$1"
output="$2"
repo_root="$(git rev-parse --show-toplevel)"
worktree="${RUNNER_TEMP:-/tmp}/jr-stations-base"

rm -rf "$worktree"
git worktree add --detach "$worktree" "$base_sha" >/dev/null
trap 'git -C "$repo_root" worktree remove --force "$worktree"' EXIT

project_dir="$worktree/apps/ios"
[ -d "$project_dir" ] || project_dir="$worktree"

if [ ! -d "$project_dir/JRStationsMapTests" ]; then
    echo "base $base_sha has no unit test target, writing an empty baseline"
    echo '{"target": "JRStationsMap.app", "files": {}}' > "$output"
    exit 0
fi

PROJECT_DIR="$project_dir" DERIVED_DATA="$worktree/build/DerivedData" \
    "$repo_root/scripts/quality/xcode.sh" unit "$worktree/build/unit.xcresult"
python3 "$repo_root/scripts/quality/coverage_gate.py" extract \
    --xcresult "$worktree/build/unit.xcresult" \
    --repo-root "$worktree" \
    --out "$output"
