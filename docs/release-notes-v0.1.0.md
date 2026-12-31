# Chronix v0.1.0 — Release Notes

**Release Date:** 2026-12-29  
**Platform:** macOS 14+ · Apple Silicon (`arm64`)  
**License:** MIT

---

## Highlights

- **Standalone Native Desktop Engine (`Chronix.app`, `816 KB` DMG)**: Pure Swift/AppKit desktop-level widgets and hardware-accelerated 4K live wallpaper playback with bundled `AppIcon.icns` and zero idle polling.
- **Chronix Studio (`Chronix-Studio-0.1.0-arm64.dmg`, `3.1 MB`)**: Clean, split-pane Tauri v2 + Rust + React 19 customization interface with real-time `1.8s` dashboard sync, live engine status, and developer info (`Jaiki-839`).
- **10 Handcrafted Clock Skins**: `Mond`, `Anurati`, `Elegance`, `Simple Clean`, `Neon Horizon`, `Horizon Split`, `Orbit Minimal`, `Chrono Editorial`, `Glass Dock`, and `Standard`, including vector-drawn geometric weekday glyphs.
- **11 Official Widgets**: Clock, Date, Calendar, Weather (Open-Meteo with offline fallback), Countdown, Custom Text, and **real Darwin/IOKit macOS telemetry** — CPU (`host_processor_info`), RAM (`host_statistics64`), Storage (APFS `URLResourceValues`), Battery (`IOPSCopyPowerSourcesInfo`), and 64-bit Network throughput (`sysctl NET_RT_IFLIST2`).
- **Customization Engine**:
  - 10 curated macOS fonts & 10 color palettes + 5 independent color pickers.
  - Liquid Glass blur (`NSVisualEffectView`), transparency (`0%` pure transparent to `92%` tint), border width, corner radius, and shadow controls.
  - Real `CATransform3D` 3D tilt & elevation depth shadow.
  - 8 GPU-composited animations (`Levitate Float`, `Calm Breathe`, `Neon Pulse`, `Glass Shimmer`, `3D Orbit`, `Spring Pop`, `Gentle Sway`) + speed control (`0.4×–2.2×`).
  - Inline widget renaming and per-section **Apply / Reset** buttons.
- **4K Live Wallpapers & Effects**:
  - Native `AVQueuePlayer` + `AVPlayerLooper` playback for 4K `MP4`, `MOV`, `M4V`, `HEIC`, `PNG`, `JPG`, `WEBP`.
  - GPU `CAEmitterLayer` / `CAGradientLayer` overlays: **Let It Snow**, **Midnight Rain**, **Sakura Petals**, **Fireflies**, **Starfield**, **Aurora Veil**, plus **3D Mouse Parallax**.
  - Energy-smart pausing (fullscreen covered, battery `<20%`, Low Power Mode).
  - Sandbox-safe **`ChronixLive.saver`** (`MH_BUNDLE`) Screen Saver with embedded active video + synced 4K Lock Screen still frame.
- **Menu Bar Quick Controls**: Pause/Resume wallpaper, Random wallpaper, Mute/Unmute, Let It Snow, Reveal Lock Screen Still, Add Widget submenu, Match Wallpaper Colors, and **real-time self CPU & RAM readout** (sampled strictly while the menu is open).

## Quick Install (Single DMG)

1. Download **`Chronix-0.1.0-arm64.dmg`** (includes both **`Chronix.app`** and **`Chronix Studio.app`**).
2. Drag both apps into **`/Applications`**.
3. Because v0.1.0 is open-source and **not Apple-notarized**, if macOS says **`"Chronix Studio" is damaged and can't be opened`**, run once in Terminal:
   ```bash
   xattr -cr "/Applications/Chronix.app" "/Applications/Chronix Studio.app"
   ```
4. Open **`Chronix.app`** and **`Chronix Studio.app`** from Applications.

See [Quick Setup Guide](quick-setup-guide.md) for Lock Screen setup, menu bar troubleshooting, and building from source.
