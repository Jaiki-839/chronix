#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_BUNDLE="$ROOT_DIR/apps/desktop/src-tauri/target/release/bundle/macos/Chronix Studio.app"
DMG_PATH="$ROOT_DIR/dist/Chronix-Studio-0.1.0-arm64.dmg"
SIGN_IDENTITY="${APPLE_SIGNING_IDENTITY:--}"

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "App bundle missing at $APP_BUNDLE; run npm run tauri:build first." >&2
  exit 1
fi

echo "[Chronix Studio] Signing $APP_BUNDLE with identity: $SIGN_IDENTITY"
if [[ "$SIGN_IDENTITY" == "-" ]]; then
  codesign --force --deep --sign - "$APP_BUNDLE"
else
  codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP_BUNDLE"
fi

echo "[Chronix Studio] Verifying signature..."
codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

cp -R "$APP_BUNDLE" "$STAGE_DIR/Chronix Studio.app"
ln -s /Applications "$STAGE_DIR/Applications"

mkdir -p "$ROOT_DIR/dist"
hdiutil create -volname "Chronix Studio" -srcfolder "$STAGE_DIR" -ov -format UDZO "$DMG_PATH"
echo "[Chronix Studio] Created DMG: $DMG_PATH"
ls -lh "$DMG_PATH"
