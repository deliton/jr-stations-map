#!/usr/bin/env bash
set -euo pipefail

usage() {
    echo "usage: $0 unit|ui|ui-full|ui-repeat RESULT_BUNDLE [TEST_IDENTIFIER...]" >&2
    exit 2
}

[ $# -ge 2 ] || usage
mode="$1"
result="$2"
shift 2

project_dir="${PROJECT_DIR:-.}"
device="${SIMULATOR:-iPhone 16}"
derived_data="${DERIVED_DATA:-build/DerivedData}"

available="$(xcrun simctl list devices available)"
if ! grep -qF "    $device (" <<<"$available"; then
    echo "error: simulator '$device' is not available on this machine. Available:" >&2
    echo "$available" >&2
    exit 1
fi

args=(
    -project "$project_dir/JRStationsMap.xcodeproj"
    -scheme JRStationsMap
    -destination "platform=iOS Simulator,name=$device,OS=latest"
    -derivedDataPath "$derived_data"
    -resultBundlePath "$result"
    CODE_SIGNING_ALLOWED=NO
    SWIFT_STRICT_CONCURRENCY=complete
    SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
    GCC_TREAT_WARNINGS_AS_ERRORS=YES
)

case "$mode" in
    unit)
        args+=(-enableCodeCoverage YES -only-testing:JRStationsMapTests)
        ;;
    ui)
        [ $# -ge 1 ] || { echo "error: ui mode needs at least one test identifier" >&2; exit 2; }
        args+=(-enableCodeCoverage NO)
        for test in "$@"; do
            args+=("-only-testing:$test")
        done
        ;;
    ui-full)
        args+=(-enableCodeCoverage NO -only-testing:JRStationsMapUITests)
        ;;
    ui-repeat)
        args+=(-enableCodeCoverage NO -only-testing:JRStationsMapUITests -test-iterations 3 -run-tests-until-failure)
        ;;
    *)
        usage
        ;;
esac

rm -rf "$result"
if command -v xcbeautify >/dev/null 2>&1; then
    renderer=()
    [ -n "${GITHUB_ACTIONS:-}" ] && renderer=(--renderer github-actions)
    xcodebuild test "${args[@]}" 2>&1 | xcbeautify "${renderer[@]}"
else
    xcodebuild test "${args[@]}"
fi
