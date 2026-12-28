#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_BUNDLE="$ROOT_DIR/dist/Chronix.app"
DMG_PATH="$ROOT_DIR/dist/Chronix-0.1.0-arm64.dmg"

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "App bundle missing; run scripts/build-phase1-app.sh first." >&2
  exit 1
fi

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

cp -R "$APP_BUNDLE" "$STAGE_DIR/Chronix.app"
ln -s /Applications "$STAGE_DIR/Applications"

hdiutil create -volname "Chronix" -srcfolder "$STAGE_DIR" -ov -format UDZO "$DMG_PATH"
echo "[Chronix] Created DMG: $DMG_PATH"
