#!/usr/bin/env bash
# لقطات الشاشة من جوه التطبيق على المحاكي. كل حزمة بتفتح على شاشتها على طول
# (DEMO_SHOT)، فمفيش تنقّل باللمس ولا إحداثيات. المحاكي هنا بلا KVM (TCG)،
# فالتطبيق بياخد حوالي دقيقة قبل أول رسمة — بنستنى لحد ما الصورة تتغيّر.
set -x
PKG=com.abdullahyasser.factory_safety
mkdir -p /tmp/shots
adb devices
adb shell wm size || true
adb shell wm density || true
adb shell svc power stayon true || true
adb shell input keyevent KEYCODE_WAKEUP || true
adb shell settings put global window_animation_scale 0 || true
adb shell settings put global transition_animation_scale 0 || true
adb shell settings put global animator_duration_scale 0 || true

shoot() {
  adb exec-out screencap -p > "/tmp/shots/$1.png" 2>/dev/null
  echo "shot $1 $(wc -c < "/tmp/shots/$1.png" 2>/dev/null)"
}

install_apk() {
  adb uninstall "$PKG" >/dev/null 2>&1 || true
  adb install -r -t "$1" || adb install -t "$1"
}

start_app() {
  adb shell am force-stop "$PKG" >/dev/null 2>&1 || true
  adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
}

# يستنى لحد ما الشاشة تتغيّر عن صورة البداية (سبلاش)، وبعدها بيستنى شوية.
wait_drawn() {
  local label="$1"
  adb exec-out screencap -p > /tmp/probe.png 2>/dev/null
  local splash
  splash=$(md5sum /tmp/probe.png | cut -d' ' -f1)
  local i
  for i in $(seq 1 30); do
    sleep 10
    adb shell input keyevent KEYCODE_WAKEUP >/dev/null 2>&1 || true
    adb exec-out screencap -p > /tmp/probe.png 2>/dev/null
    local h
    h=$(md5sum /tmp/probe.png | cut -d' ' -f1)
    if [ "$h" != "$splash" ]; then
      echo "DRAWN $label after $((i * 10))s"
      sleep 6
      return 0
    fi
  done
  echo "NOT_DRAWN $label"
  return 1
}

# 1) قبل: شاشة المحاكاة الحالية زي ما هي
install_apk /tmp/apks/before.apk
start_app
wait_drawn before || true
shoot 01_before_sim
sleep 6
shoot 01b_before_sim

# 2) بعد: معمل الونش — الأطوال الأربعة بيمشي عليهم لوحده في لوب
install_apk /tmp/apks/crane.apk
start_app
wait_drawn crane || true
for i in $(seq 1 14); do
  shoot "02_crane_$(printf '%02d' "$i")"
  sleep 1
done
adb logcat -d > /tmp/logcat.txt 2>/dev/null || true

# 3) بعد: من كروكي لمجسم — المجسم متعمل
install_apk /tmp/apks/sketch.apk
start_app
wait_drawn sketch || true
shoot 07_sketch
sleep 6
shoot 07b_sketch

ls -la /tmp/shots
