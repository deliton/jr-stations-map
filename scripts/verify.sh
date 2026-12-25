#!/usr/bin/env bash
set -uo pipefail

cd "$(git rev-parse --show-toplevel)" || exit 2

base_ref="${BASE:-origin/main}"
results=()
failed=0

missing=()
for tool in python3 ruff lizard actionlint shellcheck swift swiftlint npx gitleaks periphery xcodebuild; do
    command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
done
if [ ${#missing[@]} -gt 0 ]; then
    echo "error: missing tools: ${missing[*]}" >&2
    echo "install: brew install swiftlint gitleaks periphery node && pip3 install -r scripts/quality/requirements.txt" >&2
    exit 2
fi

if [ -n "$(git status --porcelain)" ]; then
    echo "error: commit or stash your changes first; the checks compare committed code against $base_ref" >&2
    exit 2
fi

git fetch --quiet origin main || { echo "error: could not fetch origin main" >&2; exit 2; }
base_sha="$(git merge-base "$base_ref" HEAD)"

check() {
    local name="$1"
    shift
    echo
    echo "==> $name"
    if "$@"; then
        results+=("$name -> pass")
    else
        results+=("$name -> FAIL")
        failed=1
    fi
}

in_ios_app() {
    (cd apps/ios && "$@")
}

scripts_check() {
    ruff check scripts &&
        ruff format --check scripts &&
        python3 -m unittest discover -s scripts/quality/tests -t scripts/quality &&
        shellcheck scripts/*.sh scripts/quality/*.sh &&
        actionlint
}

secrets_check() {
    gitleaks git --redact --log-opts="$base_sha..HEAD" . && gitleaks dir --redact .
}

coverage_check() {
    mkdir -p build/baseline
    scripts/quality/xcode.sh unit build/unit.xcresult &&
        python3 scripts/quality/coverage_gate.py extract --xcresult build/unit.xcresult --out build/coverage.json &&
        scripts/quality/base_coverage.sh "$base_sha" build/baseline/coverage.json &&
        git diff --name-only --diff-filter=AM "$base_sha...HEAD" > build/changed.txt &&
        git diff --name-status --find-renames -l0 --diff-filter=R "$base_sha...HEAD" > build/renamed.txt &&
        python3 scripts/quality/coverage_gate.py check --current build/coverage.json \
            --baseline build/baseline/coverage.json --changed-files build/changed.txt --renamed-files build/renamed.txt
}

ui_check() {
    local selection mode tests
    selection="$(python3 scripts/quality/e2e_select.py select --base "$base_sha" --head HEAD)" || return 1
    mode="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["mode"])' <<<"$selection")"
    echo "UI test selection: $mode"
    case "$mode" in
        none) return 0 ;;
        full) scripts/quality/xcode.sh ui-full build/ui.xcresult ;;
        selected)
            read -r -a tests <<<"$(python3 -c 'import json,sys; print(" ".join(json.load(sys.stdin)["onlyTesting"]))' <<<"$selection")"
            scripts/quality/xcode.sh ui build/ui.xcresult "${tests[@]}"
            ;;
        *) return 1 ;;
    esac
}

check "e2e map" python3 scripts/quality/e2e_select.py validate
check "scripts and workflows" scripts_check
check "swift format" swift format lint --strict --recursive --parallel apps/ios
check "swiftlint" in_ios_app swiftlint lint --strict
check "complexity" python3 scripts/quality/complexity.py
check "duplication" npx --yes jscpd@5.4.4 --config .jscpd.json
check "secrets" secrets_check
check "build, unit tests, coverage" coverage_check
check "dead code" in_ios_app periphery scan --skip-build --index-store-path ../../build/DerivedData/Index.noindex/DataStore
check "ui tests" ui_check

echo
echo "Checks against $base_ref ($base_sha):"
printf '  %s\n' "${results[@]}"
exit "$failed"
