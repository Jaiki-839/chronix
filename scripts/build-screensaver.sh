#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT_DIR/native/macos/Sources/ChronixScreenSaver/ChronixScreenSaverView.swift"
OUT_DIR="$ROOT_DIR/dist"
SAVER_BUNDLE="$OUT_DIR/ChronixLive.saver"
CLANG_CACHE="${CLANG_MODULE_CACHE_PATH:-/tmp/chronix-clang-cache}"
SWIFT_CACHE="${SWIFT_MODULE_CACHE_PATH:-/tmp/chronix-swift-cache}"

mkdir -p "$CLANG_CACHE" "$SWIFT_CACHE" "$OUT_DIR"
rm -rf "$SAVER_BUNDLE"
mkdir -p "$SAVER_BUNDLE/Contents/MacOS" "$SAVER_BUNDLE/Contents/Resources"

echo "[Chronix] Building ChronixLive.saver as Mach-O bundle (arm64)..."
CLANG_MODULE_CACHE_PATH="$CLANG_CACHE" swiftc \
  -O \
  -target arm64-apple-macosx14.0 \
  -module-cache-path "$SWIFT_CACHE" \
  -emit-library \
  -Xlinker -bundle \
  -module-name ChronixLive \
  -framework AppKit \
  -framework ScreenSaver \
  -framework AVFoundation \
  -framework CoreMedia \
  -framework QuartzCore \
  -framework Foundation \
  "$SRC" \
  -o "$SAVER_BUNDLE/Contents/MacOS/ChronixLive"

# Bundle active wallpaper directly into Contents/Resources/ so legacyScreenSaver's
# strict sandbox can ALWAYS play the 4K video without TCC denial.
python3 - "$SAVER_BUNDLE/Contents/Resources" << 'PYEOF'
import json, os, shutil, sys
res_dir = sys.argv[1]
cfg_path = os.path.expanduser("~/Library/Application Support/Chronix/config.json")
if os.path.exists(cfg_path):
    cfg = json.load(open(cfg_path))
    wp = cfg.get("wallpaper", {})
    items = wp.get("items", [])
    active_id = wp.get("activeId")
    active = next((i for i in items if i.get("id") == active_id), items[0] if items else None)
    if active and os.path.exists(active["filePath"]):
        ext = os.path.splitext(active["filePath"])[1].lower() or ".mp4"
        dest_name = f"active{ext}"
        shutil.copy2(active["filePath"], os.path.join(res_dir, dest_name))
        meta = {
            "mediaType": active.get("mediaType", "video"),
            "fileName": dest_name,
            "playbackSpeed": wp.get("playbackSpeed", 1.0),
            "fitMode": wp.get("fitMode", "fill"),
        }
        with open(os.path.join(res_dir, "meta.json"), "w") as f:
            json.dump(meta, f, indent=2)
        print(f"[Chronix] Embedded active wallpaper: {active.get('title')} ({dest_name})")
PYEOF

cat > "$SAVER_BUNDLE/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>ChronixLive</string>
  <key>CFBundleIdentifier</key>
  <string>dev.chronix.screensaver</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>Chronix Live</string>
  <key>CFBundlePackageType</key>
  <string>BNDL</string>
  <key>CFBundleShortVersionString</key>
  <string>0.1.0</string>
  <key>CFBundleVersion</key>
  <string>2</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>NSPrincipalClass</key>
  <string>ChronixScreenSaverView</string>
</dict>
</plist>
EOF

codesign --force --deep --sign - "$SAVER_BUNDLE" >/dev/null 2>&1 || true

echo "[Chronix] Built successfully: $SAVER_BUNDLE"
file "$SAVER_BUNDLE/Contents/MacOS/ChronixLive"
ls -lh "$SAVER_BUNDLE/Contents/Resources/"
