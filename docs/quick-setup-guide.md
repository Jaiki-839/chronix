# Chronix — Quick Setup Guide (macOS Apple Silicon)

**Your desktop. Your rules.**

Follow these steps to install **Chronix** (`v0.1.0`) on macOS 14+ (Apple Silicon / M-series Macs).

---

## 1. Install the Apps

Chronix ships as two lightweight Apple Silicon apps (total `< 4 MB` compressed):

| Installer | Size | Purpose |
| --- | --- | --- |
| `Chronix-0.1.0-arm64.dmg` | `~816 KB` | Standalone desktop widgets, 4K live wallpaper engine, and menu bar controls |
| `Chronix-Studio-0.1.0-arm64.dmg` | `~3.1 MB` | Customization UI (skins, fonts, glass, 3D, animations, wallpapers, telemetry) |

1. Open **`Chronix-0.1.0-arm64.dmg`** and drag **`Chronix.app`** into **Applications**.
2. Open **`Chronix-Studio-0.1.0-arm64.dmg`** and drag **`Chronix Studio.app`** into **Applications**.

> **First Launch (Important — Fix "is damaged and can't be opened")**  
> Because v0.1.0 is open-source and **not Apple-notarized**, Chrome/Safari add a quarantine flag to downloaded DMGs. On macOS 14/15/26+, Gatekeeper may say **`"Chronix Studio" is damaged and can't be opened`**.  
> Drag both apps into **`/Applications`** first, then run this one-liner in Terminal:
> ```bash
> xattr -cr "/Applications/Chronix.app" "/Applications/Chronix Studio.app"
> ```
> Then open them normally from Applications. (This only needs to be done once per install.)

---

## 2. Launch Chronix

1. Open **`Chronix.app`** from Applications.  
   It runs independently in the macOS menu bar (`clock.fill` icon) with ultra-low memory and CPU usage. You do **not** need to keep Chronix Studio or Terminal running.
2. Open **`Chronix Studio.app`** whenever you want to customize widgets, skins, animations, or wallpapers.

### Menu Bar Icon Missing?
- On macOS 26/27, open **System Settings → Menu Bar → Allow in the Menu Bar** and toggle **Chronix** ON.
- If your menu bar is set to auto-hide, move your cursor to the top edge of the screen.
- Relaunching `Chronix.app` automatically restores the menu bar icon and opens the quick inspector.

---

## 3. Customize Desktop Widgets

1. Open **Chronix Studio → Skins** and click **Apply** on any of the 10 clock skins (**Mond**, **Anurati**, **Elegance**, **Simple Clean**, **Neon Horizon**, **Horizon Split**, **Orbit Minimal**, **Chrono Editorial**, **Glass Dock**, **Standard**).
2. Open **Widgets** to add real macOS telemetry widgets (**CPU**, **RAM**, **Storage**, **Battery**, **Network**), **Date**, **Calendar**, **Weather**, **Countdown**, or **Custom Text**, and click the **Pencil** icon to rename any widget inline.
3. Open **Customize** for the split-pane live editor:
   - **Style**: Skins, clock format, timezone, 10 curated fonts, weight, size, alignment.
   - **Glass**: 10 color palettes, 5 custom color pickers, transparency (`0%` pure transparent), Liquid Glass blur, border, corner radius, shadow.
   - **Motion**: 8 GPU-accelerated animations (`Levitate`, `Breathe`, `Glow`, `Shimmer`, `3D Orbit`, `Spring`, `Sway`) + speed + 3D perspective tilt & depth.
   - **Window**: Layer (`Behind Icons` / `Desktop` / `Floating`), Spaces, Click-Through, Lock Position.
   - Click **Apply** or **Reset** on any subsection.

---

## 4. Set a 4K Live Wallpaper

1. Open **Chronix Studio → Wallpapers → + Add Wallpaper**.
2. Choose any **4K `MP4`, `MOV`, `M4V`**, or image (`HEIC`, `PNG`, `JPG`, `WEBP`). Original quality is preserved inside:
   ```text
   ~/Library/Application Support/Chronix/Wallpapers/
   ```
3. Under **Effects**, enable GPU particle overlays (**Let It Snow**, **Midnight Rain**, **Sakura Petals**, **Fireflies**, **Starfield**, **Aurora Veil**) or **3D Mouse Parallax**.
4. Under **Settings**, tune Sound, Playback Speed (`0.5×–2×`), Fit (`Fill`/`Fit`/`Stretch`), and Energy Savers (pause when covered, low battery `<20%`, Low Power Mode).

### Lock Screen & Screen Saver
- macOS restricts third-party live video overlays directly on the password prompt for system security.
- Chronix automatically syncs a crisp **4K still frame** behind the password screen (`Wallpapers → Settings → Lock Screen → Sync Still Now`).
- For **animated 4K video when idle/locked**, click **Install Live Saver**, then choose **System Settings → Screen Saver → Other → Chronix Live**.

---

## 5. Configuration & Uninstall

- **Config file**: `~/Library/Application Support/Chronix/config.json` (versioned schema v1, atomic writes)
- **Live resource usage**: Click the **Chronix** menu bar icon to view real-time `Using X.X% CPU · XX MB RAM`.
- **Uninstall**: Quit Chronix, drag `Chronix.app` and `Chronix Studio.app` to Trash, and optionally remove `~/Library/Application Support/Chronix` and `~/Library/Screen Savers/ChronixLive.saver`.

---

## 6. Build from Source (Developers)

```bash
# 1. Build standalone native engine + Chronix.app + DMG
./scripts/build-phase1-app.sh
./scripts/package-dmg.sh

# 2. Build ChronixLive.saver screen saver bundle
./scripts/build-screensaver.sh

# 3. Run unit tests
cargo test --workspace
swift test --enable-swift-testing --disable-xctest --package-path native/macos

# 4. Run or build Chronix Studio (Tauri v2)
npm install
npm run tauri:dev
npm run tauri:build
```
