#!/bin/bash
# Builds the Android APK and the Xcode project for iPhone into build/.
#   packaging/build-mobile.sh            both
#   packaging/build-mobile.sh emulator   only an APK for the Android emulator
# Needs: Godot 4.8 as "godot" with its Android and iOS export templates, a JDK and the Android SDK
# (set their paths in Godot's editor settings).
#
# The APK is signed with a TEST key that anyone can see in this repo. Before the real release, make a
# private key, keep it out of the repo, and pass it with the three variables below.
set -e
cd "$(dirname "$0")/.."
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-$PWD/packaging/android-test.keystore}"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-androiddebugkey}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-android}"
mkdir -p build/android build/ios
# Gradle is what lets the game ask for Android 10 or newer
[ -d android/build ] || godot --headless --path . --install-android-build-template --quit
if [ "$1" = emulator ]; then
  mkdir -p build/emulator
  godot --headless --path . --export-release "Android" build/emulator/night-shift.apk
  exit
fi
godot --headless --path . --export-release "Android"
rm -rf build/ios/* build/ATIERA_Night_Shift_iPhone_Xcode.zip
godot --headless --path . --export-release "iPhone"
(cd build/ios && zip -qr ../ATIERA_Night_Shift_iPhone_Xcode.zip .)
ls -lh build/android/ATIERA_Night_Shift.apk build/ATIERA_Night_Shift_iPhone_Xcode.zip
