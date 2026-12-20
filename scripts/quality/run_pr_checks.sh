#!/usr/bin/env bash
set -euo pipefail

[ $# -eq 2 ] || { echo "usage: $0 BRANCH PR_NUMBER" >&2; exit 2; }
branch="$1"
pr="$2"

for workflow in quality.yml pr-meta.yml; do
    gh workflow run "$workflow" --ref "$branch" -f pr="$pr"
    echo "started $workflow on $branch for pull request #$pr"
done
