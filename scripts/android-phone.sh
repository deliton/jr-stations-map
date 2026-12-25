#!/usr/bin/env bash
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

sdk="${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK}"
adb="$sdk/platform-tools/adb"
tools="$sdk/cmdline-tools/latest/bin"
image="system-images;android-35;default;x86_64"
app=net.sakurabit.japanstationmap
apks=apps/android/app/build/outputs/apk
output=build/android/phone
rm -rf "$output"
mkdir -p "$output"

(cd apps/android && ./gradlew --console=plain :app:assembleDebug :app:assembleDebugAndroidTest)

if [ -z "$("$adb" devices | sed -n '2p')" ]; then
    "$tools/sdkmanager" --install emulator platform-tools "$image" < /dev/null | tail -1
    echo no | "$tools/avdmanager" create avd --force --name jr-phone --package "$image" --device pixel_6
    "$sdk/emulator/emulator" -avd jr-phone -no-window -no-audio -no-boot-anim -no-snapshot \
        -gpu swiftshader_indirect > "$output/emulator.txt" 2>&1 &
    trap '"$adb" emu kill > /dev/null 2>&1 || true' EXIT
fi
timeout 400 "$adb" wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 1; done'

"$adb" install -t -r "$apks/debug/app-debug.apk"
"$adb" install -t -r "$apks/androidTest/debug/app-debug-androidTest.apk"
"$adb" shell pm clear "$app"
"$adb" shell am instrument -w "$app.test/androidx.test.runner.AndroidJUnitRunner" | tee "$output/tests.txt"
"$adb" pull "/sdcard/Android/data/$app/files/pictures" "$output" || true
"$adb" logcat -d > "$output/logcat.txt"
grep -q '^OK (' "$output/tests.txt"
