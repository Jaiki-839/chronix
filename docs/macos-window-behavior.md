# macOS Window Behavior & Verification Checklist

Chronix uses real borderless, transparent `NSWindow` instances rather than a regular floating dashboard window.

## Window Levels

| Mode | AppKit Level | Behavior |
| --- | --- | --- |
| `wallpaper` | `kCGDesktopIconWindowLevel - 1` | Sits behind Finder desktop icons; best combined with Click-Through. |
| `desktop` (default) | `kCGDesktopIconWindowLevel + 1` | Sits above desktop icons so you can drag/resize directly, while staying behind all normal application windows. |
| `floating` | `NSWindow.Level.floating` | Opt-in floating mode above normal apps and fullscreen spaces. |

## Spaces & Mission Control

- `.stationary` keeps widgets anchored on the desktop during Mission Control / Exposé instead of scattering them like document windows.
- `.ignoresCycle` excludes widgets from `Cmd+\`` window cycling.
- `all_spaces` uses `.canJoinAllSpaces`; `active_space` uses `.moveToActiveSpace` (never combined, since AppKit treats them as mutually exclusive).
- `canBecomeKey` and `canBecomeMain` return `false` so widgets never steal focus.
- `acceptsFirstMouse(for:)` returns `true` so dragging works on the first click even when Chronix is inactive.

## Multi-Monitor Persistence

Each widget stores its target monitor's **persistent UUID** (`CGDisplayCreateUUIDFromDisplayID`) plus top-left coordinates relative to that screen's `visibleFrame`. On `NSApplication.didChangeScreenParametersNotification`, widgets clamp safely back onto connected displays.

## Manual Verification Matrix (macOS)

- [ ] Launch `dist/Chronix.app`: menu bar icon appears, no Dock icon, desktop clock renders transparently.
- [ ] Open a normal app window (e.g., Finder/Safari): `desktop` layer clock stays behind it; `floating` layer stays above it.
- [ ] Invoke Mission Control: clock stays anchored in place (`.stationary`).
- [ ] Switch Spaces: `all_spaces` follows; `active_space` stays on assigned Space.
- [ ] Enable Click-Through: clicks pass through clock directly to Finder desktop / icons.
- [ ] Disable Click-Through & Unlock: drag clock to a new position, hover to see cyan outline & bottom-right resize grip, quit (`Cmd+Q`), relaunch — exact position and size restore.
- [ ] Connect/disconnect an external monitor: clock stays clamped and readable.
