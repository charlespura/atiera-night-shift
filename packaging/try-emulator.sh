#!/bin/bash
# Installs the game in a running Android emulator, opens it, and saves pictures and the log.
# This checks that the app installs and opens. GitHub's emulator has no graphics card, so it is too slow
# to load the first night and Android closes the app there. Play on a real phone to test the game itself.
app=com.charlespura.atieranightshift
out=build/emulator
adb install -r "$out/night-shift.apk" || exit 1
rm "$out/night-shift.apk"
# a freshly started emulator is still setting itself up and would restart the app
sleep 75
# no system pop-ups over the game, and a small screen because the emulator has no graphics card
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global hide_error_dialogs 1
adb shell wm size 540x1200
adb shell wm density 210
sleep 5
adb logcat -c
open() { adb shell am start -n $app/com.godot.game.GodotAppLauncher > /dev/null; }
open
sleep 20
adb shell pidof $app > /dev/null || { echo "opening again"; open; }
opened=no
shot() { adb shell pidof $app > /dev/null && opened=yes; adb exec-out screencap -p > "$out/$1.png"; echo "picture $1  alive: $(adb shell pidof $app)"; }
sleep 70; shot 1
sleep 30; shot 2
# "Start your shift" on the title screen
w=1200; h=540
echo "screen $w x $h"
k=$((h * 1000 / 720))
adb shell input tap $((200 * k / 1000)) $((h / 2 - 95 * k / 1000))
sleep 150; shot 3
adb shell input swipe $((w * 6 / 10)) $((h / 2)) $((w * 8 / 10)) $((h / 2)) 1500
sleep 40; shot 4
adb logcat -d > "$out/logcat.txt"
grep -E "godot|Godot|vulkan|Vulkan|AndroidRuntime|FATAL" "$out/logcat.txt" | tail -60
echo "opened: $opened"
[ $opened = yes ]
