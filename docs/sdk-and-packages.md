# Chronix SDK & `.chronix` Package Format

Chronix v1 packages are **declarative**. Community creators define layout, metadata, styling, and bounded permissions without shipping arbitrary native code or unrestricted scripts.

## Package Structure

A `.chronix` package directory (or archive in future releases) contains:

```text
my-widget/
├── manifest.json     # Validated by chronix-package
├── widget.json       # Declarative widget definition
└── assets/           # Optional static assets (icons, fonts)
```

## Required Manifest Fields

```json
{
  "formatVersion": 1,
  "id": "com.example.tokyo-desk-clock",
  "name": "Tokyo Desk Clock",
  "version": "0.1.0",
  "author": "Community Example",
  "license": "MIT",
  "description": "Minimal clock pinned to Asia/Tokyo.",
  "chronixVersion": ">=0.1.0, <1.0.0",
  "kind": "widget",
  "permissions": ["system_time"],
  "updateCadence": { "mode": "wall_clock_aligned", "include_seconds": false },
  "entrypoint": "widget.json"
}
```

## Security & Performance Guardrails

- **Reverse-DNS ID validation** prevents package collisions.
- **Semver runtime checks** reject incompatible manifests early.
- **Executable rejection**: v1 requires `.json` or `.toml` entrypoints and rejects `.dylib`, `.so`, `.sh`, or binary entrypoints.
- **Battery guardrail**: `interval` cadences under `1000 ms` are rejected by `chronix-package`.
- **Least-privilege permissions**: Every capability (`system_time`, `system_cpu`, `system_memory`, `system_storage`, `system_battery`, `system_network`, `network_https`, `local_config_read`) must be declared explicitly.
