# Changelog

All notable changes to grok-desktop are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Initial public release
- `install.sh` — creates desktop + menu launcher for the Grok Build TUI
- `uninstall.sh` — clean removal of only the files this tool created
- `verify.sh` + `SHA256SUMS` — supply chain verification
- Committed Grok-branded icon (assets/grok-icon.png)
- Cross-desktop-environment support via XDG conventions + `Terminal=true`
- `--dry-run`, `--force`, and clear safety messaging
- Full documentation (README, CHANGELOG, engineering notes, ADR scaffolding)

### Security & Hygiene
- All paths derived from `$HOME` / `xdg-user-dir`
- No sudo, no network calls at runtime, no credential handling
- Scripts are intentionally small and heavily commented

## [0.1.0] - 2026-06-27

First release. Extracted from personal setup and generalized for safe public sharing.

[Unreleased]: https://github.com/spanklitch/grok-desktop/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/spanklitch/grok-desktop/releases/tag/v0.1.0
