#!/bin/bash
# Puts the Windows game together in build/windows. Works on any computer with Godot 4.8 and its export
# templates; nothing for Windows is run here.  tools/build_windows.sh <godot>
set -uo pipefail
godot=$(realpath "$1")
cd "$(dirname "$0")/.."
tools/get_addons.sh windows || exit 1
rm -rf build/windows
mkdir -p build/windows
# It complains that the Windows add-ons don't run on this computer. That's fine, they only have to be packed.
"$godot" --headless --path . --import > build/import.txt 2>&1
"$godot" --headless --path . --export-release Windows build/windows/Mewcid.exe > build/export.txt 2>&1
if grep -E "SCRIPT ERROR|Parse Error" build/import.txt build/export.txt; then
	exit 1
fi
for file in Mewcid.exe Mewcid.pck gdcef.dll libcef.dll gdcef_helper.exe icudtl.dat locales/en-US.pak libnobodywho-godot-x86_64-pc-windows-msvc-release.dll; do
	if [ ! -s "build/windows/$file" ]; then
		echo "$file is missing"
		tail -40 build/export.txt
		exit 1
	fi
done
mkdir -p build/windows/licenses
cp addons/godot_cef/LICENSE build/windows/licenses/godot_cef.txt
cp addons/nobodywho/LICENSE build/windows/licenses/nobodywho.txt
cp data/CREDITS.md build/windows/licenses/CREDITS.txt
cp docs/READ_ME_FIRST.txt build/windows/
echo "Ready: build/windows"
