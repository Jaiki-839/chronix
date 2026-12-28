# Contributing to Chronix

Thank you for helping build Chronix! We welcome bug reports, documentation improvements, official widget refinements, themes, and architecture proposals.

## Development Workflow

1. Fork the repository and create a feature branch from `main`.
2. Keep changes focused and modular inside the appropriate crate, app, or native module.
3. Follow our engineering rules:
   - No fake native integrations or placeholder system metrics.
   - No silent error swallowing—propagate and log errors clearly.
   - Respect low idle CPU usage (prefer event-driven updates and wall-clock aligned timers over tight polling).
   - Add unit tests for config schemas, validation, scheduling, and pure logic.
   - Document any Swift ↔ Rust ABI changes in `docs/swift-rust-bridge.md`.
4. Verify your changes before opening a PR:
   - Swift native engine: `swift build --package-path native/macos && swift test --package-path native/macos`
   - Rust crates: `cargo test --workspace`
   - Studio frontend: `npm run build --workspace apps/studio`
5. Submit a clear pull request describing motivation, testing performed on macOS, and screenshots for UI changes.

## Contributing Themes & Declarative Widgets

- Built-in themes live in `themes/` as versioned JSON files.
- Declarative widgets follow the `.chronix` schema documented in `docs/sdk-and-packages.md`.
- Do not include remote executable code or unrestricted native permission requests in community definitions.

## License

By contributing, you agree that your contributions will be licensed under the [MIT License](LICENSE).
