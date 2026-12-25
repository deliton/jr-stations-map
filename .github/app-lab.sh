A=$ANDROID_HOME/platform-tools/adb
P=net.sakurabit.japanstationmap
mkdir -p lab
ls -la apps/android/app/build/outputs/apk/debug
$A install -t apps/android/app/build/outputs/apk/debug/app-debug.apk
shot() { $A exec-out screencap -p > "lab/$1.png"; }
open() { $A shell am force-stop $P; $A shell am start -W -n $P/.MainActivity "$@"; }
$A shell am start -n $P/.MainActivity --ef splashSeconds 6 --ez drawnPhotos true
sleep 4; shot 01-splash
sleep 6; shot 02-onboarding
$A shell pm grant $P android.permission.ACCESS_FINE_LOCATION
$A shell input tap 540 2150; sleep 12; shot 03-map
for r in station/Q801046 nearby/Q801046 place/Q1046403 credits line/Q1157044-jr-west; do
  open --ez skipSplash true --es route "$r"; sleep 8; shot "04-$(echo $r | tr / -)"
done
$A shell input keyevent 4; sleep 6; shot 05-back-to-map
$A logcat -d | grep -E "AndroidRuntime|FATAL|ANR in|sakurabit" | tail -150
