#!/usr/bin/env bash
# لقطات الشاشة من جوه التطبيق على المحاكي. كل حزمة بتفتح على شاشتها على طول
# (DEMO_SHOT)، فمفيش أي تنقّل باللمس ولا إحداثيات.
set -x
PKG=com.abdullahyasser.factory_safety
mkdir -p /tmp/shots
adb devices
adb shell wm size
adb shell wm density
adb shell settings put global window_animation_scale 0 || true
adb shell settings put global transition_animation_scale 0 || true
adb shell settings put global animator_duration_scale 0 || true

shoot() {
  adb exec-out screencap -p > "/tmp/shots/$1.png" 2>/dev/null
  echo "shot $1 $(stat -c%s "/tmp/shots/$1.png" 2>/dev/null)"
}

install_apk() {
  adb uninstall "$PKG" >/dev/null 2>&1 || true
  adb install -r -t "$1" || adb install -t "$1"
}

start_app() {
  adb shell am force-stop "$PKG" >/dev/null 2>&1 || true
  adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
}

# 1) قبل: شاشة المحاكاة الحالية زي ما هي
install_apk /tmp/before.apk
start_app
sleep 18
shoot 01_before_sim
sleep 3
shoot 01b_before_sim
adb logcat -d > /tmp/logcat_before.txt 2>/dev/null || true

# 2) بعد: معمل الونش — الأطوال الأربعة بيمشي عليها لوحده
install_apk /tmp/crane.apk
start_app
sleep 8
for i in $(seq 1 14); do
  shoot "02_crane_$(printf '%02d' "$i")"
done
adb logcat -d > /tmp/logcat.txt 2>/dev/null || true

# 3) بعد: من كروكي لمجسم — المجسم متعمل
install_apk /tmp/sketch.apk
start_app
sleep 16
shoot 07_sketch
sleep 3
shoot 07b_sketch

ls -la /tmp/shots
