#!/bin/bash
# Does a new version really take the place of the old one, and does the old one come back when the new one is broken?
# Tries it with the plain engine, a copy of the game in a folder of its own, and no add-ons. Works on Linux and, in Git
# Bash, on Windows.   tools/check_update.sh <godot> <an empty folder> [the engine to run, if that is another file]
set -uo pipefail
godot=$(realpath "$1")
runs=$(realpath "${3:-$1}")
mkdir -p "$2"
top=$(realpath "$2")
here="$top/it's a game"
mkdir -p "$here/update"
cd "$(dirname "$0")/.."
kept=""
[ -f data/version.json ] && kept=$(cat data/version.json)
"$godot" --headless --path . --import > /dev/null 2>&1
pack() { # number, file
	echo "{\"number\": $1, \"parts\": \"check\"}" > data/version.json
	"$godot" --headless --path . --export-pack Windows "$(native "$2")" > "$top/pack$1.txt" 2>&1
	[ -s "$2" ] || { echo "FAIL  no pack for $1"; tail -20 "$top/pack$1.txt"; exit 1; }
}
native() { command -v cygpath > /dev/null && cygpath -m "$1" || echo "$1"; }
announce() { # number, file
	cp "$2" "$here/update/new.pck"
	echo "{\"number\": $1, \"parts\": \"check\", \"sha256\": \"$(sha256sum < "$2" | cut -c1-64)\", \"size\": $(wc -c < "$2" | tr -d ' ')}" > "$here/update/new.tmp"
	mv "$here/update/new.tmp" "$here/update/new.json"
}
number() { grep -o '"number": [0-9]*' "$here/update/state.json" 2>/dev/null | head -1 | grep -o '[0-9]*$'; }
running() { grep -o '"running": [0-9]*' "$here/update/state.json" 2>/dev/null | grep -o '[0-9]*$'; }
wait_for() { # what, how
	for i in $(seq 180); do
		if eval "$2"; then echo "ok    $1 (after $i s)"; return; fi
		sleep 1
	done
	echo "FAIL  $1: version $(number), $(ls "$here/update" | tr '\n' ' ')"
	cat "$here/update/state.json" 2>/dev/null | head -40
	if [ "$name" = Mewcid.exe ]; then tasklist //FI "IMAGENAME eq Mewcid.exe"; tasklist //FI "IMAGENAME eq powershell.exe"; fi
	bad=1
}
bad=0
pack 1 "$top/one.pck"
pack 2 "$top/two.pck"
if [ -n "$kept" ]; then echo "$kept" > data/version.json; else rm -f data/version.json; fi
head -c 100000 /dev/urandom > "$top/three.pck"
name=Mewcid; case "$godot" in *.exe) name=Mewcid.exe;; esac
cp "$runs" "$here/$name"
chmod +x "$here/$name"
cp "$top/one.pck" "$here/Mewcid.pck"
(cd "$here" && "./$name" --headless -- --updates > "$top/first.txt" 2>&1 &)
wait_for "the first version runs" '[ "$(number)" = 1 ] && [ "$(running)" -ge 9 ]'
announce 2 "$top/two.pck"
wait_for "the new one takes its place" '[ "$(number)" = 2 ] && [ "$(running)" -ge 9 ]'
cmp -s "$here/Mewcid.pck" "$top/two.pck" && echo "ok    and stays there" || { echo "FAIL  the file isn't the new one"; bad=1; }
sleep 3
announce 3 "$top/three.pck"
wait_for "a broken one is thrown out" '[ -f "$here/update/bad.json" ]'
wait_for "and the one before comes back" 'cmp -s "$here/Mewcid.pck" "$top/two.pck" && [ "$(number)" = 2 ] && [ "$(running)" -ge 5 ] && [ "$(running)" -le 60 ] && [ -f "$here/update/bad.json" ]'
announce 3 "$top/three.pck"
sleep 25
[ "$(number)" = 2 ] && [ "$(running)" -ge 20 ] && echo "ok    and isn't tried again" || { echo "FAIL  it was tried again"; bad=1; }
stop() { if [ "$name" = Mewcid.exe ]; then taskkill //F //IM Mewcid.exe > /dev/null 2>&1; else kill $(for p in /proc/[0-9]*; do [ "$(readlink "$p/exe" 2>/dev/null)" = "$here/$name" ] && basename "$p"; done) 2>/dev/null; fi; }
[ -f "$here/update/stuck.txt" ] && echo "      one of them didn't get to an end and had to be stopped"
grep -A3 '"errors"' "$here/update/state.json" | head -5
stop
# With PAGE set: an old version finds the real one on the project's page, all by itself.
if [ -n "${PAGE:-}" ] && curl -fsSL --retry 3 -o "$top/newest.json" "$PAGE/newest.json"; then
	sleep 3
	newest=$(grep -o '"number": *[0-9]*' "$top/newest.json" | grep -o '[0-9]*$')
	echo "{\"number\": 1, \"parts\": \"$(grep -o '"parts": *"[^"]*"' "$top/newest.json" | cut -d'"' -f4)\"}" > data/version.json
	"$godot" --headless --path . --export-pack Windows "$(native "$top/old.pck")" > "$top/packold.txt" 2>&1
	if [ -n "$kept" ]; then echo "$kept" > data/version.json; else rm -f data/version.json; fi
	rm -rf "$here/update"
	cp "$top/old.pck" "$here/Mewcid.pck"
	(cd "$here" && "./$name" --headless -- --updates > "$top/old.txt" 2>&1 &)
	wait_for "it finds version $newest on the page and becomes it" '[ "$(number)" -ge "$newest" ] 2>/dev/null && [ "$(running)" -ge 9 ]'
	stop
fi
exit $bad
