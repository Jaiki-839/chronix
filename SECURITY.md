# Security Policy

## Security Model

Chronix is designed around clear permission boundaries:

- **Declarative-first widgets**: Third-party `.chronix` packages define layout, styling, and approved data bindings without executing arbitrary native code.
- **Permission validation**: Every `.chronix` manifest declares requested capabilities (e.g., `system.time`, `system.metrics`, `network.https`). Packages requesting undeclared or disallowed permissions are rejected by `chronix-package`.
- **No silent privilege escalation**: Chronix does not request Accessibility, Screen Recording, or Full Disk Access permissions unless a future opt-in feature explicitly requires them and explains why.
- **Safe config persistence**: Configuration writes use atomic temporary-file-then-rename operations with strict schema version checks and bounded field validation.

## Reporting a Vulnerability

If you discover a security vulnerability in Chronix:

1. **Do not** open a public GitHub issue with exploit details.
2. Report it privately using GitHub Security Advisories on the Chronix repository (or directly to the maintainers).
3. Include affected component/version, reproduction steps, and potential impact.

Maintainers aim to acknowledge reports within 72 hours and provide a remediation plan once reproduced.
