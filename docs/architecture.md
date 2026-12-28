# Chronix Architecture

Chronix is split into five independent, testable systems so UI, desktop windowing, configuration, and community extensibility stay cleanly decoupled.

```mermaid
flowchart LR
    Studio["Chronix Studio (React / Tauri 2)"] --> Config["config.json (Atomic Schema v1)"]
    Studio --> Core["Chronix Core (Rust)"]
    Core --> Engine["Chronix Engine (Rust Scheduler + FFI)"]
    Engine -->|"C ABI (chronix_native.h)"| Native["Chronix Native (Swift / AppKit)"]
    Config -->|"kqueue DispatchSource (zero poll)"| Native
    Native --> Windows["Desktop-level NSWindow instances"]
    SDK["Chronix SDK & .chronix Validator"] --> Core
```

## System Boundaries

1. **Chronix Core (`crates/chronix-core`, `crates/chronix-config`)**
   - Single source of truth for versioned `ChronixConfig` (`schemaVersion: 1`), widget CRUD, validation, theme application, and atomic persistence (`write temp -> fsync -> rename`).
2. **Chronix Engine (`crates/chronix-engine`)**
   - Wall-clock aligned scheduling math, position clamping, `NativeWindowBackend` trait (enabling headless tests), and `extern "C"` FFI declarations matching `chronix_native.h`.
3. **Chronix Native (`native/macos`)**
   - Pure AppKit / CoreGraphics / QuartzCore engine compiled natively for Apple Silicon (`arm64`).
   - Owns real transparent borderless `NSWindow` instances, window levels (`wallpaper`, `desktop`, `floating`), Mission Control & Spaces behavior, click-through, drag/resize interaction, multi-monitor UUID anchoring, `NSVisualEffectView` Liquid Glass blur, and exact wall-clock aligned `DispatchSourceTimer` wakeups.
   - Ships with `ChronixDesktop` (a standalone Phase 1 macOS menu bar accessory app with a native Quick Inspector) and exports `libChronixNative.a` + `libChronixNativeDynamic.dylib` for Rust/Tauri linking.
4. **Chronix Studio (`apps/studio`, `apps/desktop`)**
   - React + TypeScript + Vite + Tailwind CSS v4 interface packaged in Tauri 2.
   - Communicates through typed Tauri commands backed by `chronix-core` and writes the shared `config.json` watched instantaneously via `kqueue`.
5. **Chronix SDK & Packages (`crates/chronix-sdk`, `crates/chronix-package`)**
   - Defines declarative `.chronix` package manifests, semver compatibility checks, minimum polling intervals (>= 1000 ms), and capability-based permissions (`system_time`, `system_cpu`, etc.) with no arbitrary native execution in v1.
