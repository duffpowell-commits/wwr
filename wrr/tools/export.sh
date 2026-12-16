#!/usr/bin/env bash
# Exports a web build (zipped) and a debug-signed Android APK of the current tree to OUT.
# Needs Godot 4.8 export templates and an Android SDK path in Godot's editor settings.
# The APK is signed with Godot's own debug key, never the studio keystone.
cd "$(dirname "$0")/.."
OUT="${1:-/tmp/wrr-export}"
rm -rf "$OUT"; mkdir -p "$OUT/web"
godot --headless --path . --export-debug "Web" "$OUT/web/index.html" > "$OUT/web.log" 2>&1
(cd "$OUT/web" && zip -qr "../wrr-m1-web.zip" .)
godot --headless --path . --export-debug "Android" "$OUT/wrr-m1-debug.apk" > "$OUT/apk.log" 2>&1
ls -la "$OUT"
