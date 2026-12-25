#!/usr/bin/env bash
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

sdk="${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK}"
adb="$sdk/platform-tools/adb"
tools="$sdk/cmdline-tools/latest/bin"
case "$(uname -m)" in
    arm64 | aarch64) chip=arm64-v8a ;;
    *) chip=x86_64 ;;
esac
image="system-images;android-35;default;$chip"
app=net.sakurabit.japanstationmap
apks=apps/android/app/build/outputs/apk
output=build/android/phone
phone_home=build/android/avd
rm -rf "$output"
mkdir -p "$output"

(cd apps/android && ./gradlew --console=plain :app:assembleDebug :app:assembleDebugAndroidTest)

if [ -z "$("$adb" devices | sed -n '2p')" ]; then
    export ANDROID_AVD_HOME="$PWD/$phone_home"
    mkdir -p "$ANDROID_AVD_HOME"
    "$tools/sdkmanager" --install emulator platform-tools "$image" < /dev/null | tail -1
    echo no | "$tools/avdmanager" create avd --force --name jr-phone --package "$image" --device medium_phone
    "$sdk/emulator/emulator" -avd jr-phone -no-window -no-audio -no-boot-anim -no-snapshot -memory 4096 \
        -gpu swiftshader_indirect > "$output/emulator.txt" 2>&1 &
    trap '"$adb" emu kill > /dev/null 2>&1 || true' EXIT
fi
ready=
for _ in $(seq 1 200); do
    ready="$("$adb" shell getprop sys.boot_completed 2> /dev/null | tr -d '\r')" || true
    [ "$ready" = 1 ] && break
    sleep 2
done
[ "$ready" = 1 ] || { echo "The phone did not start"; exit 1; }

"$adb" install -t -r "$apks/debug/app-debug.apk"
"$adb" install -t -r "$apks/androidTest/debug/app-debug-androidTest.apk"
walk() {
    "$adb" shell pm clear "$app"
    "$adb" shell am instrument -w -e "$1" "$app.LocationFlowTest" \
        "$app.test/androidx.test.runner.AndroidJUnitRunner" | tee "$output/$2.txt"
    "$adb" pull "/sdcard/Android/data/$app/files/pictures" "$output" || true
}
if [ -n "${JR_WALK:-}" ]; then
    "$adb" shell am instrument -w -e class "$app.$JR_WALK" "$app.test/androidx.test.runner.AndroidJUnitRunner"
    "$adb" pull "/sdcard/Android/data/$app/files/pictures" "$output" || true
    "$adb" logcat -d > "$output/logcat.txt"
    exit 0
fi
walk notClass walk-without-location
walk class walk-with-location
"$adb" logcat -d > "$output/logcat.txt"
for walked in "$output"/walk-*.txt; do
    grep -q '^OK (' "$walked"
done
