#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NATIVE_DIR="$ROOT_DIR/native/macos"
BUILD_ROOT="${CHRONIX_BUILD_ROOT:-/tmp/chronix-build}"
CLANG_CACHE="${CLANG_MODULE_CACHE_PATH:-/tmp/chronix-clang-cache}"
SWIFT_CACHE="${SWIFT_MODULE_CACHE_PATH:-/tmp/chronix-swift-cache}"
SPM_CACHE="${SPM_CACHE_PATH:-/tmp/chronix-spm-cache}"
OUT_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$OUT_DIR/Chronix.app"

mkdir -p "$CLANG_CACHE" "$SWIFT_CACHE" "$SPM_CACHE" "$OUT_DIR"

echo "[Chronix] Building native macOS release binary (arm64)..."
CLANG_MODULE_CACHE_PATH="$CLANG_CACHE" swift build \
  -c release \
  --arch arm64 \
  --package-path "$NATIVE_DIR" \
  --disable-sandbox \
  --cache-path "$SPM_CACHE" \
  --scratch-path "$BUILD_ROOT" \
  -Xswiftc -module-cache-path -Xswiftc "$SWIFT_CACHE" \
  --product ChronixDesktop

BIN_PATH="$(CLANG_MODULE_CACHE_PATH="$CLANG_CACHE" swift build \
  -c release \
  --arch arm64 \
  --package-path "$NATIVE_DIR" \
  --disable-sandbox \
  --cache-path "$SPM_CACHE" \
  --scratch-path "$BUILD_ROOT" \
  --show-bin-path)/ChronixDesktop"

echo "[Chronix] Assembling $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"
cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/Chronix"
chmod +x "$APP_BUNDLE/Contents/MacOS/Chronix"
if [[ -f "$ROOT_DIR/apps/desktop/src-tauri/icons/icon.icns" ]]; then
  cp "$ROOT_DIR/apps/desktop/src-tauri/icons/icon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

cat > "$APP_BUNDLE/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>Chronix</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundleIdentifier</key>
  <string>dev.chronix.desktop</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>Chronix</string>
  <key>CFBundleDisplayName</key>
  <string>Chronix</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>0.1.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>NSSupportsAutomaticGraphicsSwitching</key>
  <true/>
</dict>
</plist>
EOF

# Sign cleanly so Gatekeeper / Apple Silicon signature verification passes.
# Set APPLE_SIGNING_IDENTITY="Developer ID Application: ..." for notarized releases.
SIGN_IDENTITY="${APPLE_SIGNING_IDENTITY:--}"
codesign --force --deep --sign "$SIGN_IDENTITY" "$APP_BUNDLE"
codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"

echo "[Chronix] Built successfully: $APP_BUNDLE"
ls -lh "$APP_BUNDLE/Contents/MacOS/Chronix"
