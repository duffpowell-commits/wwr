#!/usr/bin/env bash
# An update, on a real Android (GitHub's emulator): does the new build go in over the old one, and is the save still there?
#   tools/update_on_android.sh over <old.apk> <new.apk>   the new one installed over the old one, the way a file is
#   tools/update_on_android.sh live <old.apk> <code>      the old one finds build <code> on the real download page by itself
# Needs adb with one emulator up (`adb root` has to work: that's how the save is read). It plays by touch, and prints a small
# picture of every step into the log as base64. Last line: UPDATE ON ANDROID PASS or FAIL.
set -uo pipefail
how="$1" old="$2" new="$3"
pkg=com.duffpowell.wrr save=/data/data/$pkg/files/wrr_save.json fails=0

say() { echo "== $*"; }
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fails=$((fails + 1)); fi; }
shot() {
  adb exec-out screencap -p > "shot_$1.png"
  python3 - "shot_$1.png" <<'P' || echo "(no picture of $1)"
import base64, io, sys
from PIL import Image
b = io.BytesIO(); im = Image.open(sys.argv[1]).convert("RGB"); im.thumbnail((640, 640)); im.save(b, "JPEG", quality=45)
print("PICTURE", sys.argv[1], base64.b64encode(b.getvalue()).decode())
P
}
code() { adb shell dumpsys package $pkg | grep -m1 -oE 'versionCode=[0-9]+' | cut -d= -f2; }
first() { adb shell dumpsys package $pkg | grep -m1 -oE 'firstInstallTime=.*'; }
sum() { adb shell "sha256sum $save 2>/dev/null" | cut -d' ' -f1; }
# A place on the screen, in thousandths of it, so the size of the phone doesn't matter.
tap() { adb shell input tap $((W * $1 / 1000)) $((H * $2 / 1000)); }
screen() { # waits for the game to say it is on a screen
  for _ in $(seq 60); do adb logcat -d 2>/dev/null | grep -q "Screen: $1" && { sleep 4; return 0; }; sleep 2; done
  return 1
}
words() { # presses something of Android's own by the words on it
  for _ in $(seq "${2:-20}"); do
    adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1
    at=$(adb shell cat /sdcard/ui.xml 2>/dev/null | python3 -c '
import re, sys
for t, a, b, c, d in re.findall(r"text=\"([^\"]*)\"[^>]*bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\"", sys.stdin.read()):
    if re.fullmatch(sys.argv[1], t, re.I): print((int(a) + int(c)) // 2, (int(b) + int(d)) // 2); break' "$1")
    [ -n "$at" ] && { adb shell input tap $at; echo "pressed \"$1\" at $at"; return 0; }
    sleep 2
  done
  echo "never saw \"$1\""; return 1
}
start() { # opens the app, again if Android was too busy to do it the first time
  adb logcat -c
  for _ in $(seq 10); do
    adb shell monkey -p $pkg -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1; sleep 5
    adb shell dumpsys window | grep -m1 mCurrentFocus | grep -q "$pkg" && return 0
  done
}

adb root > /dev/null; adb wait-for-device; sleep 20      # a phone that has just started is still busy
adb uninstall $pkg > /dev/null 2>&1

say "the old app: $(aapt2 dump badging "$old" 2>/dev/null | grep -m1 ^package)"
check "the old app installs" 'adb install "$old"'
before=$(code); born=$(first)
start
check "it gets to the title" 'screen title'
read -r W H <<< "$(adb exec-out screencap -p | python3 -c 'import io, sys; from PIL import Image; print(*Image.open(io.BytesIO(sys.stdin.buffer.read())).size)')"
say "the screen is $W x $H"
shot old_title
if [ "$how" = live ]; then       # it offers the newer build straight away: LATER, so there is a save to keep first
  sleep 12; shot offered; tap 602 674; sleep 3; shot later
fi
tap 190 746                       # NEW GAME, alone on its row
check "NEW GAME starts a day" 'screen home'
sleep 6; shot old_home
kept=$(sum)
check "there is a save" '[ -n "$kept" ]'
[ -n "$kept" ] || { shot no_save; echo "UPDATE ON ANDROID FAIL: no save, so nothing to try"; exit 1; }
adb shell am force-stop $pkg

if [ "$how" = over ]; then
  want=$(aapt2 dump badging "$new" 2>/dev/null | grep -m1 -oE "versionCode='[0-9]+'" | tr -dc 0-9)
  check "build $want installs over build $before" 'adb install -r "$new"'
else
  want="$new"
  start
  check "it gets to the title again" 'screen title'
  sleep 15; shot offer
  tap 430 672                     # UPDATE NOW
  for _ in $(seq 60); do sleep 3; adb shell dumpsys window | grep -m1 mCurrentFocus | grep -qi installer && break; done
  sleep 3; shot android_asks
  if words "Settings" 4; then     # the first time, Android wants to know this app may install apps
    sleep 2; words "Allow from this source" 10; sleep 2; shot allowed; adb shell input keyevent KEYCODE_BACK; sleep 3
    shot back_in_the_game
    adb shell dumpsys window | grep -m1 mCurrentFocus | grep -qi installer || tap 430 672     # INSTALL
    sleep 4
  fi
  words "Update|Install" 20; shot installing
  for _ in $(seq 40); do [ "$(code)" = "$want" ] && break; sleep 3; done
  sleep 3; shot after
fi

check "Android has build $want now, it had $before" '[ "$(code)" = "$want" ] && [ "$want" -gt "$before" ]'
check "it is the same app, updated, not a new one" '[ "$(first)" = "$born" ]'
check "the save is the same, byte for byte" '[ "$(sum)" = "$kept" ]'
adb shell am force-stop $pkg
start
check "the new build gets to the title" 'screen title'
sleep 8; shot new_title
tap 284 746                       # CONTINUE, which is only there with a save
check "CONTINUE loads the old build's save" 'for _ in $(seq 20); do adb logcat -d | grep -q "Loaded save: day 1" && break; sleep 2; done; adb logcat -d | grep -q "Loaded save: day 1"'
sleep 8; shot new_home
adb logcat -d | grep -E "godot" | grep -E "ERROR|LOG:" | tail -25
[ "$fails" = 0 ] && echo "UPDATE ON ANDROID PASS: $how, build $before to $want" || { echo "UPDATE ON ANDROID FAIL ($fails)"; exit 1; }
