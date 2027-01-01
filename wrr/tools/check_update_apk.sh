#!/usr/bin/env bash
# What a self-updating APK has to carry, read out of the finished file (from Total Foxup's release/check_apk.sh).
#   tools/check_update_apk.sh <apk> <build number> [aapt2]
set -euo pipefail
apk="$1" code="$2" tool="${3:-$(command -v aapt2)}"
bad() { echo "UPDATE APK FAIL: $1"; exit 1; }
[ "$(unzip -p "$apk" assets/build_code.txt 2>/dev/null | tr -d '[:space:]')" = "$code" ] || bad "it doesn't carry build number $code"
inside=$("$tool" dump badging "$apk" 2>/dev/null | grep -oE "versionCode='[0-9]+'" | head -1 | tr -dc 0-9)
[ "$inside" = "$code" ] || bad "Android would call it build ${inside:-nothing}, the game calls itself $code"
asks=$("$tool" dump permissions "$apk" 2>/dev/null | grep -oE "uses-permission: name='[^']+'" | cut -d"'" -f2 | sort | tr '\n' ' ')
[ "$asks" = "android.permission.INTERNET android.permission.REQUEST_INSTALL_PACKAGES " ] || bad "it asks for: ${asks:-nothing}"
tree=$("$tool" dump xmltree --file AndroidManifest.xml "$apk" 2>/dev/null)
grep -q 'androidx.core.content.FileProvider' <<< "$tree" || bad "the installer couldn't read the download"
echo "UPDATE APK PASS: build $code"
