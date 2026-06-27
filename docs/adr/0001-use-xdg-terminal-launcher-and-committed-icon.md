# 0001. Use XDG Terminal=true launcher + committed icon asset

- **Status:** Accepted
- **Date:** 2026-06-27

## Context

We want a desktop shortcut that works for most Linux users with minimal configuration. The original implementation was written for a single user's machine (hard-coded `/home/seiler` paths and `xfce4-terminal`).

Different distributions and desktop environments (GNOME, XFCE, KDE, etc.) have different preferred terminals and different ways of launching graphical applications. Hard-coding a specific terminal emulator creates fragility.

At the same time, we want the icon and the launcher description to be fully auditable when someone forks or reviews the project. Downloading an icon at install time would add a network surface.

## Decision

- Use the standard `.desktop` `Terminal=true` mechanism (with a full path to the `grok` binary) as the primary launch method. This delegates terminal choice to the user's desktop environment.
- Ship a committed 512×512 PNG in `assets/grok-icon.png` and copy it to the standard user icon directory.
- Provide `install.sh` and `uninstall.sh` that only ever write under `$HOME`, using `xdg-user-dir` where available.
- Add `verify.sh` + `SHA256SUMS` so users can cryptographically confirm the exact files they are about to run.

## Consequences

**Positive:**
- Works across a wide range of desktop environments without us maintaining a giant case statement for terminal flags.
- The entire deliverable (code + icon + checksums) can be reviewed offline after a `git clone`.
- Extremely easy for others to fork and rebrand by swapping the icon and a few strings.
- Uninstall is clean and explicit.

**Trade-offs accepted:**
- We lose the ability to force `--hide-menubar`, custom window titles, or specific geometry for every possible terminal (users who care can edit the generated `.desktop` file).
- Some very old or minimal desktop environments may not honor `Terminal=true` perfectly; we document the manual edit path.
- We still copy a full PNG instead of generating a purely vector "G" at runtime (we chose auditability over a few bytes).

## Alternatives considered

- Hard-code `xfce4-terminal` / `gnome-terminal` / `kitty` etc. with case statements — rejected for maintenance burden and poor portability.
- Generate the icon procedurally with Python/PIL at install time — rejected because it adds a runtime dependency and makes the delivered icon non-auditable.
- Use `xdg-terminal-exec` (the new freedesktop proposal) as the only mechanism — rejected because it is not installed by default on many stable distros yet.
- One-line `curl | bash` installer that fetches everything — rejected on security and reviewability grounds.
