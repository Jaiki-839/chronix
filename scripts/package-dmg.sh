#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NATIVE_APP="$ROOT_DIR/dist/Chronix.app"
STUDIO_APP="$ROOT_DIR/apps/desktop/src-tauri/target/release/bundle/macos/Chronix Studio.app"
DMG_PATH="$ROOT_DIR/dist/Chronix-0.1.0-arm64.dmg"
SIGN_IDENTITY="${APPLE_SIGNING_IDENTITY:--}"

if [[ ! -d "$NATIVE_APP" ]]; then
  echo "Native app missing at $NATIVE_APP; run scripts/build-phase1-app.sh first." >&2
  exit 1
fi

sign_app() {
  local app="$1"
  if [[ "$SIGN_IDENTITY" == "-" ]]; then
    codesign --force --deep --sign - "$app"
  else
    codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" "$app"
  fi
  codesign --verify --deep --strict --verbose=2 "$app"
}

echo "[Chronix] Verifying & signing Chronix.app..."
sign_app "$NATIVE_APP"

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

cp -R "$NATIVE_APP" "$STAGE_DIR/Chronix.app"

if [[ -d "$STUDIO_APP" ]]; then
  echo "[Chronix] Verifying & signing Chronix Studio.app..."
  sign_app "$STUDIO_APP"
  cp -R "$STUDIO_APP" "$STAGE_DIR/Chronix Studio.app"
else
  echo "[Chronix] Note: Chronix Studio.app not found; packaging Chronix.app only." >&2
fi

ln -s /Applications "$STAGE_DIR/Applications"

mkdir -p "$ROOT_DIR/dist"
hdiutil create -volname "Chronix" -srcfolder "$STAGE_DIR" -ov -format UDZO "$DMG_PATH"
echo "[Chronix] Created unified DMG: $DMG_PATH"
ls -lh "$DMG_PATH"
shasum -a 256 "$DMG_PATH"
