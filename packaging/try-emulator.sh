#!/bin/bash
# Installs the game in a running Android emulator, opens it, and saves pictures and the log.
app=com.charlespura.atieranightshift
out=build/emulator
adb install -r "$out/night-shift.apk" || exit 1
rm "$out/night-shift.apk"
# a freshly started emulator is still setting itself up and would restart the app
sleep 75
adb logcat -c
open() { adb shell am start -n $app/com.godot.game.GodotAppLauncher > /dev/null; }
open
sleep 20
adb shell pidof $app > /dev/null || { echo "opening again"; open; }
shot() { adb exec-out screencap -p > "$out/$1.png"; echo "picture $1  alive: $(adb shell pidof $app)"; }
sleep 70; shot 1
sleep 30; shot 2
# "Start your shift" on the title screen
size=$(adb shell dumpsys window displays | grep -oE 'cur=[0-9]+x[0-9]+' | head -1 | tr -d 'cur=')
w=${size%x*}; h=${size#*x}
echo "screen $w x $h"
k=$((h * 1000 / 720))
adb shell input tap $((200 * k / 1000)) $((h / 2 - 95 * k / 1000))
sleep 120; shot 3
adb shell input swipe $((w * 6 / 10)) $((h / 2)) $((w * 8 / 10)) $((h / 2)) 1500
sleep 20; shot 4
adb logcat -d > "$out/logcat.txt"
grep -E "godot|Godot|vulkan|Vulkan|AndroidRuntime|FATAL" "$out/logcat.txt" | tail -60
adb shell pidof $app > /dev/null
