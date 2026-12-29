# Changelog

All notable changes to Chronix are documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-29

### Added
- Monorepo architecture with modular Rust crates (`chronix-config`, `chronix-core`, `chronix-engine`, `chronix-sdk`, `chronix-package`), Swift/AppKit native layer (`native/macos`), Tauri 2 desktop wrapper (`apps/desktop`), and React/Vite/Tailwind Studio (`apps/studio`).
- Native macOS desktop clock widget engine with 10 Rainmeter-inspired skins (`Mond`, `Anurati`, `Elegance`, `Simple Clean`, `Neon Horizon`, `Horizon Split`, `Orbit Minimal`, `Chrono Editorial`, `Glass Dock`, `Standard`) and vector geometric weekday glyphs.
- Real Phase 3 macOS widgets: CPU (`host_processor_info`), RAM (`host_statistics64`), Storage (APFS), Battery (IOKit), Network (64-bit `sysctl NET_RT_IFLIST2`), Date, Calendar, Countdown, Custom Text, and Weather (Open-Meteo with offline fallback).
- Customization suite: 10 curated macOS fonts, 10 color palettes, 5 custom color pickers, Liquid Glass blur & transparency, `CATransform3D` 3D tilt/depth, 8 GPU Core Animation effects with speed control, inline widget renaming, and per-section `Apply`/`Reset` actions.
- 4K live wallpaper engine (`AVQueuePlayer` + `AVPlayerLooper`) supporting `MP4`, `MOV`, `M4V`, `HEIC`, `PNG`, `JPG`, `WEBP`, with ambient GPU particle effects (`Let It Snow`, `Midnight Rain`, `Sakura Petals`, `Fireflies`, `Starfield`, `Aurora Veil`), 3D mouse parallax, energy savers, and Lock Screen still sync.
- Sandbox-safe `ChronixLive.saver` (`MH_BUNDLE`) macOS Screen Saver embedding the active 4K video for idle/locked playback.
- Live menu bar self-process CPU & RAM readout (`SelfProcessMonitor`) updating strictly while the menu is open, plus wallpaper quick controls and reopen icon restoration.
- Apple Silicon release installers: `Chronix-0.1.0-arm64.dmg` (`816 KB`) and `Chronix-Studio-0.1.0-arm64.dmg` (`3.1 MB`), plus [Quick Setup Guide](docs/quick-setup-guide.md) and [Release Notes](docs/release-notes-v0.1.0.md).
