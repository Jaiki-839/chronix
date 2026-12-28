# Changelog

All notable changes to Chronix are documented in this file.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-28 (Phase 1 MVP)

### Added
- Monorepo architecture with modular Rust crates (`chronix-config`, `chronix-core`, `chronix-engine`, `chronix-sdk`, `chronix-package`), Swift/AppKit native layer (`native/macos`), Tauri 2 desktop wrapper (`apps/desktop`), and React/Vite/Tailwind Studio (`apps/studio`).
- Native macOS desktop clock widget powered by AppKit `NSWindow`:
  - Transparent borderless windows with configurable layer (`wallpaper`, `desktop`, `floating`).
  - Stationary Mission Control & Spaces behavior (`canJoinAllSpaces` / `activeSpace`).
  - Click-through mode, drag-to-reposition, corner resize handle, lock position, and focus-free operation.
  - Multi-display UUID anchoring and dynamic monitor reconfiguration clamping.
  - Digital, Analog, and Hybrid clock modes, 12h/24h, seconds toggle, timezone selection, custom date formatting.
  - Typography presets, custom font family/size/weight, colors, opacity, corner radius, alignment, spacing, shadow, and native `NSVisualEffectView` Liquid Glass blur.
  - Exact wall-clock aligned `DispatchSourceTimer` scheduling (1 wake/min with seconds off).
  - Event-driven config file watcher and atomic JSON persistence.
  - Native macOS menu bar accessory item and built-in Phase 1 native inspector window.
  - C ABI bridge (`chronix_native.h`) for Rust/Tauri integration.
- Built-in themes (`themes/`) and official widget manifests (`widgets/`), including declarative Clock and Phase 3 widget specs.
- Documentation for architecture, Swift ↔ Rust bridge, `.chronix` package spec, and macOS window behavior.
- Packaging and performance measurement scripts in `scripts/`.
