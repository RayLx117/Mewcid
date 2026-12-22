#!/bin/bash
# Fetches the add-ons that are too big for git, see addons/README.md.
# tools/get_addons.sh [windows]   With "windows" it keeps only what the Windows game needs, so another
#                                 computer can put the game together without running any of it.
# ADDON_CACHE: a folder to keep the downloads in.
set -euo pipefail
cd "$(dirname "$0")/.."
cache=${ADDON_CACHE:-.godot/downloads}
mkdir -p "$cache"

get() { # address, checksum, file
	if ! echo "$2  $cache/$3" | sha256sum --check --status 2>/dev/null; then
		echo "Fetching $3"
		curl -fSL --retry 4 -o "$cache/$3" "$1"
		echo "$2  $cache/$3" | sha256sum --check --quiet # stops here if it isn't exactly the right file
	fi
}

get https://github.com/dsh0416/godot-cef/releases/download/v2.2.1/godot_cef-v2.2.1.zip \
	cbf6e3348402f8e6b33443029a3512199c2cd9ce86389ab7a54da9e331ea3ff3 godot_cef.zip
get https://github.com/nobodywho-ooo/nobodywho/releases/download/nobodywho-godot-v14.0.0/nobodywho-godot-nobodywho-godot-v14.0.0.zip \
	d41a140c9294a0ee2b1cfb108f64e8ffce890c9ac89b6df63fe3b767af6e984e nobodywho.zip

rm -rf addons/godot_cef addons/nobodywho "$cache/open"
mkdir -p "$cache/open"
if [ "${1:-}" = windows ]; then
	unzip -q "$cache/godot_cef.zip" 'dist/addons/godot_cef/bin/x86_64-pc-windows-msvc/*' 'dist/addons/godot_cef/icons/*' \
		dist/addons/godot_cef/godot_cef.gdextension dist/addons/godot_cef/LICENSE -d "$cache/open"
	unzip -q "$cache/nobodywho.zip" 'bin/addons/nobodywho/*x86_64-pc-windows-msvc-release.dll' bin/addons/nobodywho/nobodywho.gdextension \
		bin/addons/nobodywho/icon.svg bin/addons/nobodywho/LICENSE -d "$cache/open"
	sed -i '/^\(linux\|macos\|android\|ios\|windows.arm64\|windows.*arm64\)[a-z0-9_.]* *= *"/d' \
		"$cache/open/dist/addons/godot_cef/godot_cef.gdextension" "$cache/open/bin/addons/nobodywho/nobodywho.gdextension"
else
	unzip -q "$cache/godot_cef.zip" 'dist/addons/godot_cef/*' -d "$cache/open"
	unzip -q "$cache/nobodywho.zip" 'bin/addons/nobodywho/*' -x '*.pdb' -d "$cache/open"
fi
mv "$cache/open/dist/addons/godot_cef" "$cache/open/bin/addons/nobodywho" addons/
rm -rf "$cache/open"
echo "The add-ons are in place."
