#!/usr/bin/env bash
# Sign only the isolated preview, with a separately provisioned debug key.
set -euo pipefail
if [ "$#" -ne 4 ]; then
  echo 'usage: sign_preview.sh SDK_BUILD_TOOLS_DIR UNSIGNED_APK DEBUG_KEYSTORE SIGNED_APK' >&2
  exit 2
fi
sdk=$1; input=$2; key=$3; output=$4
[[ -f "$input" && -f "$key" && ! -e "$output" ]]
badging=$("$sdk/aapt" dump badging "$input")
identity=$(awk -F"'" '/^package: name=/{print $2; exit}' <<< "$badging")
[[ "$identity" == com.duffpowell.duffquest.fulldaypreview ]] || { echo 'Not the after-work preview package; refusing to sign' >&2; exit 2; }
grep -q '^application-debuggable' <<< "$badging" || { echo 'Not a debug build' >&2; exit 2; }
: "${WRR_PREVIEW_DEBUG_PASSWORD:?set the separate debug keystore password}"
temp_dir=$(mktemp -d /tmp/wrr-apartment-sign.XXXXXX)
trap 'rm -rf "$temp_dir"' EXIT
repaired="$temp_dir/repaired.apk"
aligned="$temp_dir/aligned.apk"
python3 "$(dirname "$0")/repair_preview_manifest.py" "$input" "$repaired"
"$sdk/zipalign" -P 16 -f 4 "$repaired" "$aligned"
"$sdk/apksigner" sign --ks "$key" --ks-key-alias androiddebugkey --ks-pass env:WRR_PREVIEW_DEBUG_PASSWORD --key-pass env:WRR_PREVIEW_DEBUG_PASSWORD --out "$output" "$aligned"
"$sdk/apksigner" verify --verbose --print-certs "$output"
"$sdk/zipalign" -P 16 -c 4 "$output"
