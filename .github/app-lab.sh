A=$ANDROID_HOME/platform-tools/adb
P=net.sakurabit.japanstationmap
mkdir -p lab
ls -la apps/android/app/build/outputs/apk/debug
$A install -t apps/android/app/build/outputs/apk/debug/app-debug.apk
$A install -t apps/android/app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk
shot() { $A exec-out screencap -p > "lab/$1.png"; }
$A shell am start -W -n $P/.MainActivity --ef splashSeconds 6 --ez drawnPhotos true
sleep 3; shot 01-splash
sleep 6; shot 02-onboarding
$A shell am instrument -w $P.test/androidx.test.runner.AndroidJUnitRunner
$A pull /sdcard/Android/data/$P/files/pictures/. lab/
$A logcat -d | grep -E "AndroidRuntime|FATAL|ANR in|sakurabit" | tail -80
