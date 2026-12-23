#!/bin/bash
# Builds the Windows installer and the Mac app into build/.
# Needs: Godot 4.8 as "godot" with its export templates installed, and NSIS (makensis).
set -e
cd "$(dirname "$0")/.."
mkdir -p build/windows build/mac
godot --headless --path . --import
godot --headless --path . -s res://packaging/licenses.gd
godot --headless --path . --export-release "Windows"
godot --headless --path . --export-release "Mac"
(cd build && zip -q mac/ATIERA_Night_Shift_Mac.zip LICENSES.txt)
makensis -V2 packaging/windows.nsi
ls -lh build/ATIERA_Night_Shift_Setup.exe build/mac/ATIERA_Night_Shift_Mac.zip
