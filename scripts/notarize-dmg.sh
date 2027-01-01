#!/bin/bash
# Notarize and staple a disk image built by Tauri, then check that Gatekeeper accepts it and the app inside.
#   ./scripts/notarize-dmg.sh <file.dmg>
#
# Tauri signs the disk image but notarizes only the app in it.
# Credentials: APPLE_API_KEY, APPLE_API_ISSUER and APPLE_API_KEY_PATH (the same variables Tauri uses),
# or NOTARY_PROFILE with the name of a profile saved by "xcrun notarytool store-credentials".
set -euo pipefail
DMG="${1:?usage: notarize-dmg.sh <file.dmg>}"
die() { echo "error: $*" >&2; exit 1; }

if [ -n "${NOTARY_PROFILE:-}" ]; then
  AUTH=(--keychain-profile "$NOTARY_PROFILE")
else
  AUTH=(--key "${APPLE_API_KEY_PATH:?}" --key-id "${APPLE_API_KEY:?}" --issuer "${APPLE_API_ISSUER:?}")
fi

WORK="$(mktemp -d)"
MOUNT="$WORK/mount"
cleanup() {
  [ ! -d "$MOUNT" ] || hdiutil detach -quiet "$MOUNT" || true
  rm -rf "$WORK/result.json"
  rmdir "$MOUNT" "$WORK" 2>/dev/null || true
}
trap cleanup EXIT

echo "Notarizing $(basename "$DMG")..."
xcrun notarytool submit "$DMG" "${AUTH[@]}" --wait --output-format json > "$WORK/result.json" || true
ID="$(plutil -extract id raw "$WORK/result.json")" || die "the upload failed: $(cat "$WORK/result.json")"
STATUS="$(plutil -extract status raw "$WORK/result.json")"
if [ "$STATUS" != "Accepted" ]; then
  xcrun notarytool log "$ID" "${AUTH[@]}" >&2 || true
  die "notarization ended with status $STATUS (submission $ID)"
fi
xcrun stapler staple "$DMG"

spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
mkdir "$MOUNT"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$MOUNT" "$DMG"
for app in "$MOUNT"/*.app; do
  codesign --verify --deep --strict --verbose=2 "$app"
  xcrun stapler validate "$app"
  spctl --assess --type execute --verbose=2 "$app"
done
