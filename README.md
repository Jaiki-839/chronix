# Chronix

**Your desktop. Your rules.**

An open-source, MIT-licensed desktop customization and native widget platform for macOS, engineered for Apple Silicon.

Chronix brings Rainmeter-inspired desktop extensibility to macOS without compromising native feel, window management, battery life, or security. Widgets run as real borderless, transparent, desktop-level `NSWindow` instances backed by a modular Rust core and configured through **Chronix Studio**.

---

## Architecture

Chronix is organized into five independent systems inside one monorepo:

| System | Path | Responsibility |
| --- | --- | --- |
| **Chronix Core** | `crates/chronix-core`, `crates/chronix-config` | Application state, widget registry, lifecycle, events, versioned JSON/TOML configuration schema |
| **Chronix Engine** | `crates/chronix-engine` | Widget scheduling, lifecycle coordination, layout persistence, Swift/AppKit C ABI bridge |
| **Chronix Native** | `native/macos` | Swift/AppKit transparent desktop windows, window levels, click-through, Spaces, Mission Control, multi-display UUID anchoring, native Liquid Glass blur, wall-clock aligned timers |
| **Chronix Studio** | `apps/studio`, `apps/desktop` | Tauri 2 desktop host + React/TypeScript/Vite/Tailwind customization interface |
| **Chronix SDK & Packages** | `crates/chronix-sdk`, `crates/chronix-package` | Declarative widget SDK contracts, `.chronix` versioned package format, permission boundaries, validation |

## Repository Layout

```text
chronix/
├── apps/
│   ├── desktop/          # Tauri 2 desktop application (src-tauri)
│   └── studio/           # React + TypeScript + Vite + Tailwind customization studio
├── crates/
│   ├── chronix-config/   # Versioned config schema (JSON/TOML) & atomic persistence
│   ├── chronix-core/     # State, widget registry, lifecycle, event bus
│   ├── chronix-engine/   # Scheduler, layout engine, FFI bridge to ChronixNative
│   ├── chronix-sdk/      # Public SDK types & widget contracts
│   └── chronix-package/  # .chronix manifest format, validator, permission model
├── native/
│   └── macos/            # SwiftPM package (ChronixNative library + standalone Phase 1 runner + C header)
├── widgets/              # Official declarative widget definitions (Clock + Phase 3 specs)
├── themes/               # Built-in themes (Obsidian Glass, Arctic Frost, Solar Amber, Minimal Mono)
├── examples/             # Community SDK examples
├── docs/                 # Architecture, Swift↔Rust bridge, SDK, and packaging guides
└── scripts/              # Build, .app bundle, DMG packaging, and resource measurement scripts
```

## Prerequisites

- **macOS 14+** on **Apple Silicon** (`arm64`)
- **Swift 6+ / Xcode Command Line Tools** (`xcode-select --install`)
- **Rust stable** (`rustup`) for workspace crates and Tauri host
- **Node.js 20+** and `npm` for Chronix Studio
- **Tauri CLI v2** (`@tauri-apps/cli`) for full desktop packaging

> **Phase 1 Standalone Native Build**: `native/macos` builds and runs directly with Swift + AppKit alone (`./scripts/build-phase1-app.sh`) with zero external dependencies, producing a real `Chronix.app` desktop clock bundle.

## Quick Start

### 1. Build & Launch Native Desktop Clock (Phase 1)

```bash
./scripts/build-phase1-app.sh
open dist/Chronix.app
```

Chronix runs as a lightweight menu bar accessory with a real transparent desktop clock window. Configuration persists atomically at:

```text
~/Library/Application Support/Chronix/config.json
```

### 2. Run Rust Core Tests (requires Rust toolchain)

```bash
cargo test --workspace
```

### 3. Run Chronix Studio (requires Node dependencies & Rust/Tauri)

```bash
npm install
npm run dev --workspace apps/studio
# Full Tauri desktop app:
npm run tauri:dev
```

## Documentation

- [Quick Setup Guide (v0.1.0 DMG Install)](docs/quick-setup-guide.md)
- [Release Notes (v0.1.0)](docs/release-notes-v0.1.0.md)
- [Architecture Overview](docs/architecture.md)
- [Swift ↔ Rust Bridge Specification](docs/swift-rust-bridge.md)
- [Chronix SDK & `.chronix` Package Format](docs/sdk-and-packages.md)
- [macOS Window Behavior & Testing Guide](docs/macos-window-behavior.md)

## Security & Ecosystem

Community widgets start as **declarative definitions** with explicit, validated permission boundaries. Untrusted third-party code is never executed with unrestricted native privileges. See [SECURITY.md](SECURITY.md) for reporting vulnerabilities.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).

## License

[MIT](LICENSE)
