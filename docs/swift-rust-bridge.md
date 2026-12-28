# Swift ↔ Rust Bridge Specification

The boundary between `crates/chronix-engine` (Rust) and `native/macos` (Swift/AppKit) uses a minimal, UTF-8 JSON C ABI defined in [chronix_native.h](../native/macos/include/chronix_native.h).

## Threading Contract

- AppKit window creation, mutation, and teardown **must** execute on the macOS main thread.
- Every `@_cdecl` entry point in `ChronixBridge.swift` safely dispatches synchronously onto `DispatchQueue.main` when called from a background Rust/Tokio thread.
- Callbacks (`ChronixNativeEventCallback`) pass borrowed UTF-8 JSON pointers valid only for the duration of the invocation; Rust must copy immediately.

## Memory Ownership

- Functions returning `char *` (`chronix_native_list_displays_json`, `chronix_native_list_fonts_json`) allocate with `strdup`.
- Callers **must** release returned pointers using `chronix_native_free_string`.

## Error Codes

| Code | Meaning |
| --- | --- |
| `0` | Success |
| `-1` | Null pointer or invalid UTF-8 input |
| `-2` | JSON schema decode failure |
| `-3` | Target widget ID not found |

## Shared Schema Compatibility

Both Swift (`Models.swift`) and Rust (`schema.rs`) serialize identical `camelCase` field names for structs and `snake_case` values for enums:

- `schemaVersion`: integer (`1`)
- `use24Hour`, `showSeconds`, `clickThrough`, `displayId`, `blurEnabled`
- Enums: `"digital" | "analog" | "hybrid"`, `"wallpaper" | "desktop" | "floating"`, `"all_spaces" | "active_space"`

Both sides verify schema compatibility via unit tests (`cAbiJsonRoundTripMatchesRustSchema` in Swift and `json_round_trip_matches_swift_schema` in Rust).
