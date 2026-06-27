# Engineering Notes & Runbook

Operational knowledge for building, shipping, and debugging grok-desktop — written so someone other than the original author can run it. These are hard-won gotchas; most cost a build cycle (or several) to diagnose the first time. Organized by area, mostly as *symptom → cause → fix*.

The architecture *why* lives in [`adr/`](adr/); this file is the *how* and the *what bit us*.

---

## 1. Build & CI

- This is a pure shell + asset project. No compilation step.
- Releases are just tagged commits. The important artifacts are the scripts + `assets/grok-icon.png` + `SHA256SUMS`.
- After any change to install/uninstall/verify or the icon, regenerate `SHA256SUMS` and test `./verify.sh --strict`.

## 2. Desktop launcher behavior

### Symptom: Double-click does nothing or shows "untrusted launcher"
**Cause:** Modern desktops (especially recent GNOME, XFCE) treat `.desktop` files on the Desktop with extra caution.
**Fix:**
- The installer already runs `gio set ... metadata::trusted true` when `gio` is present.
- User can right-click → "Allow Launching".
- Make sure the file has the executable bit (`chmod 755` — installer does this).

### Symptom: Launches but window has ugly title or menu bar
**Cause:** We use the portable `Terminal=true` mechanism. Different terminals interpret title/icon differently.
**Fix:** User can edit the generated `.desktop` file and switch to an explicit invocation:
```ini
Exec=kitty --title Grok bash -c '/home/you/.local/bin/grok; exec bash'
Terminal=false
```
Document this in README for power users.

## 3. Icon installation

- We copy a committed PNG because it is the most auditable approach.
- We also attempt to populate a few `hicolor/...` sizes using Python+PIL if available (best effort, never fatal).
- If a user wants their own branding they simply replace the file in `assets/` before running install.

## 4. Finding the grok binary

The installer searches:
1. `command -v grok`
2. `$HOME/.local/bin/grok`
3. `$HOME/.grok/bin/grok`
4. `$HOME/.grok/downloads/grok-linux-x86_64`
5. A couple of system locations

If nothing is found it still writes the launcher pointing at the most common path (`$HOME/.local/bin/grok`) and prints a warning. This matches how the official xAI installer lays things out.

## 5. Credentials & secrets

- None. This tool never touches `~/.grok/auth.json`, never reads environment variables containing keys, and never makes network requests.
- The only data it writes are three files:
  - `~/.local/share/icons/grok.png`
  - `~/Desktop/Grok.desktop`
  - `~/.local/share/applications/grok.desktop`
- Uninstall removes exactly those (plus best-effort hicolor copies).

## 6. Cross-distro / cross-DE testing notes

Tested patterns (add more as they are verified):
- XFCE + xfce4-terminal (original use case)
- GNOME + gnome-terminal or Ptyxis
- KDE + konsole
- WezTerm / Kitty users (they often have `Terminal=true` working well)

If you find a desktop environment where the generated launcher behaves badly, open an issue with the DE + terminal combination and the exact `Exec=` line that works for you. We prefer to keep the default simple and document the edit rather than grow a huge case statement.

## 7. Forking / rebranding checklist

- [ ] Replace `assets/grok-icon.png`
- [ ] Update Name/Comment strings in `install.sh` (they are written into the .desktop)
- [ ] Update README.md, LICENSE, and this file
- [ ] Run `./install.sh --dry-run` locally
- [ ] Run `./verify.sh --strict`
- [ ] Commit + tag
- [ ] Tell downstream users to review the diff and the scripts before running
