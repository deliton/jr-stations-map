#!/usr/bin/env bash
set -euo pipefail

usage() {
    echo "usage: $0 build|unit|ui|ui-full|ui-repeat RESULT_BUNDLE [TEST_IDENTIFIER...]" >&2
    echo "       XCODE_SKIP_BUILD=1 runs the tests against the products of an earlier 'build'" >&2
    exit 2
}

[ $# -ge 2 ] || usage
mode="$1"
result="$2"
shift 2

project_dir="${PROJECT_DIR:-.}"
device="${SIMULATOR:-iPhone 16}"
derived_data="${DERIVED_DATA:-build/DerivedData}"
source_packages="${SOURCE_PACKAGES:-$derived_data/SourcePackages}"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! udid="$(xcrun simctl list devices available --json | python3 "$script_dir/simulator.py" "$device")"; then
    echo "error: simulator '$device' is not available on this machine. Available:" >&2
    xcrun simctl list devices available >&2
    exit 1
fi

common=(
    -project "$project_dir/JRStationsMap.xcodeproj"
    -scheme JRStationsMap
    -destination "platform=iOS Simulator,id=$udid"
    -derivedDataPath "$derived_data"
    -clonedSourcePackagesDirPath "$source_packages"
    -skipPackagePluginValidation
    -skipMacroValidation
    CODE_SIGNING_ALLOWED=NO
)
test_args=(-resultBundlePath "$result" -parallel-testing-enabled NO)
skip_build="${XCODE_SKIP_BUILD:-0}"
coverage=NO
selection=()

case "$mode" in
    build)
        coverage=YES
        ;;
    unit)
        coverage=YES
        selection=(-only-testing:JRStationsMapTests)
        ;;
    ui)
        [ $# -ge 1 ] || { echo "error: ui mode needs at least one test identifier" >&2; exit 2; }
        for test in "$@"; do
            selection+=("-only-testing:$test")
        done
        ;;
    ui-full)
        selection=(-only-testing:JRStationsMapUITests)
        ;;
    ui-repeat)
        selection=(-only-testing:JRStationsMapUITests)
        test_args+=(-test-iterations 3 -run-tests-until-failure)
        ;;
    *)
        usage
        ;;
esac

if [ "$skip_build" = "1" ]; then
    [ "$mode" != "build" ] || { echo "error: XCODE_SKIP_BUILD=1 has nothing to do in build mode" >&2; exit 2; }
    coverage=YES
fi
common+=(-enableCodeCoverage "$coverage")

renderer=()
[ -n "${GITHUB_ACTIONS:-}" ] && renderer=(--renderer github-actions)

raw_log_dir="$(dirname "$result")/logs"
mkdir -p "$raw_log_dir"

xcodebuild_phase() {
    local phase="$1"
    shift
    local started="$SECONDS"
    local raw_log="$raw_log_dir/$mode-$phase.log"
    echo "==> xcodebuild $phase on $device ($udid)"
    if command -v xcbeautify >/dev/null 2>&1; then
        xcodebuild "$phase" "$@" 2>&1 | tee "$raw_log" | xcbeautify ${renderer[@]+"${renderer[@]}"}
    else
        xcodebuild "$phase" "$@" 2>&1 | tee "$raw_log"
    fi
    echo "==> xcodebuild $phase took $((SECONDS - started))s"
    sed -n '/Build Timing Summary/,/SUCCEEDED/p' "$raw_log" | grep ' seconds' || true
}

boot_log="$(mktemp)"
xcrun simctl bootstatus "$udid" -b >"$boot_log" 2>&1 &
boot_pid=$!

if [ "$skip_build" != "1" ]; then
    xcodebuild_phase build-for-testing "${common[@]}" ${selection[@]+"${selection[@]}"} -showBuildTimingSummary
fi

boot_wait="$SECONDS"
if ! wait "$boot_pid"; then
    echo "error: simulator $device ($udid) did not boot" >&2
    cat "$boot_log" >&2
    exit 1
fi
echo "==> waited $((SECONDS - boot_wait))s for the simulator"

[ "$mode" != "build" ] || exit 0

rm -rf "$result"
xcodebuild_phase test-without-building "${common[@]}" "${selection[@]}" "${test_args[@]}"
