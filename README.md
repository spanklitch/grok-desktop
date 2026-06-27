# grok-desktop

**One-command installer for a Grok-branded desktop shortcut on Linux.** Launches the official Grok Build TUI (from xAI) in a terminal window with a single double-click.

- **Platform:** Linux (any modern DE: GNOME, XFCE, KDE, etc.)
- **Status:** Ready to use. Current release: see [CHANGELOG](CHANGELOG.md).
- **Publisher:** [spanklitch](https://github.com/spanklitch)

> A small, auditable utility. No background services, no telemetry, no privileges.

---

## What it does

After running the installer you get:

- A desktop icon named **Grok**
- The same entry in your application menu
- A properly branded 512×512 icon installed in the standard user icon location
- A launcher that starts `grok` inside your terminal

Double-click the icon → your terminal opens running the Grok Build TUI.

## Features

- Works with the official `grok` binary (wherever the xAI installer put it)
- Uses `Terminal=true` + full path for maximum desktop environment compatibility
- Installs icon + `.desktop` files following XDG conventions
- Idempotent and safe (only writes under `$HOME`)
- Includes `uninstall.sh`
- Ships with checksums and a `verify.sh` for supply-chain confidence
- Easy to fork and rebrand

## Design principles

1. **Least surprise** — uses the same locations and conventions as other well-behaved Linux desktop apps.
2. **Reviewable** — the entire tool is <200 lines of well-commented bash.
3. **Fork-friendly** — replace the icon asset and you have your own branded launcher.
4. **No magic** — no sudo, no network calls at runtime, no daemons.

## Architecture

```mermaid
flowchart LR
    User[Double-click] --> Desktop["Grok.desktop (Terminal=true)"]
    Desktop --> DE["Desktop Environment"]
    DE --> Term["Preferred terminal emulator"]
    Term --> Grok["~/.local/bin/grok (or PATH)"]
    Grok --> TUI["Grok Build TUI (full-screen)"]
```

| Component | Choice | Rationale |
|-----------|--------|-----------|
| Launcher format | `.desktop` + `Terminal=true` | Most portable across DEs |
| Icon location | `~/.local/share/icons/grok.png` + hicolor best-effort | Standard user-writable path |
| Icon source | Committed PNG in `assets/` | Auditable, no runtime download |
| Verification | `SHA256SUMS` + `verify.sh` | Users can confirm integrity after clone |

### Project layout

```
grok-desktop/
├── install.sh
├── uninstall.sh
├── verify.sh
├── SHA256SUMS
├── LICENSE
├── README.md
├── CHANGELOG.md
├── assets/
│   └── grok-icon.png
└── docs/
    ├── engineering-notes.md
    └── adr/
```

## Installation

```bash
git clone https://github.com/spanklitch/grok-desktop.git
cd grok-desktop
./install.sh
```

Options:
```bash
./install.sh --dry-run          # preview only
./install.sh --force            # overwrite existing files
./install.sh --terminal kitty   # (reserved for future explicit terminal control)
```

After install, double-click **Grok** on your desktop.

If your desktop environment shows a warning about an untrusted launcher the first time, right-click the icon and choose **Allow Launching**.

## Uninstall

```bash
cd grok-desktop
./uninstall.sh
```

This removes the desktop launcher, menu entry, and icon files. It does **not** touch your `grok` binary or any projects.

## Forking & customizing (for other people / other brands)

1. Fork the repo.
2. Replace `assets/grok-icon.png` with your own 512×512 PNG (square works best).
3. (Optional) Edit the `Name=`, `Comment=`, and `Exec=` lines inside `install.sh`.
4. Update `README.md` and `LICENSE` with your info.
5. Run `./verify.sh` locally, then commit.
6. Push and tell people to `git clone YOURFORK && cd ... && ./install.sh`

Because everything is under `$HOME` and fully parameterized, the script is safe for others to run after they review it.

## Security & verification

**Before you run anything from the internet, review the code.**

This project provides two layers of protection:

1. **Human review** — The scripts are short and heavily commented. Read `install.sh`.
2. **Cryptographic verification**:

```bash
# After cloning
./verify.sh

# Or fetch the canonical checksums directly (even without cloning the whole repo)
sha256sum -c <(curl -fsSL https://raw.githubusercontent.com/spanklitch/grok-desktop/main/SHA256SUMS)
```

The installer:
- Never uses `sudo`
- Never writes outside your home directory
- Performs no network requests
- Does not read or transmit any credentials or project data

We also follow the secret-hygiene practices from the parent org (no keys, tokens, or user-specific paths in the committed tree).

## Privacy

This tool creates local `.desktop` files and copies an icon. It stores nothing, phones home to nothing, and does not inspect your files or environment beyond locating the `grok` binary.

## Documentation

- [CHANGELOG.md](CHANGELOG.md) — release history (Keep a Changelog + SemVer)
- [docs/adr/](docs/adr/) — architecture decision records
- [docs/engineering-notes.md](docs/engineering-notes.md) — operational notes
- `CLAUDE.md` (in the source repo only) — detailed working journal

## Contributing

Issues and PRs welcome. Keep changes small and reviewable.

When adding features, please also update:
- `verify.sh` / `SHA256SUMS` will be regenerated by the maintainer on release
- The appropriate section of `docs/engineering-notes.md`

## License

MIT — see [LICENSE](LICENSE).

---

© 2026 spanklitch and contributors.
