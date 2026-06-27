#!/bin/bash
# grok-desktop — One-command installer for a Grok (xAI) desktop shortcut on Linux.
#
# Usage:
#   ./install.sh [--dry-run] [--force] [--terminal NAME] [--help]
#
# This script:
#   - Locates your grok binary (PATH or common install locations)
#   - Installs a Grok-branded icon to ~/.local/share/icons/
#   - Creates a .desktop launcher on your Desktop and in the applications menu
#   - Makes the launcher executable and (where supported) trusted
#   - Never requires sudo and only writes to your $HOME
#
# Security note for reviewers:
#   - No network calls after clone
#   - No secret material, no credentials, no PII
#   - All paths derived from $HOME / xdg-user-dir
#   - set -euo pipefail
#   - Every file written is shown before writing when --dry-run is used
#
# Forking / customizing:
#   Replace assets/grok-icon.png with your own 512x512 PNG.
#   Edit the Name/Comment/Exec construction below if you change the binary name.

set -euo pipefail

# ─────────────────────────────────────────────────────────────────────────────
# Colors & helpers
# ─────────────────────────────────────────────────────────────────────────────
if [ -t 1 ]; then
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    RED='\033[0;31m'
    BLUE='\033[0;34m'
    BOLD='\033[1m'
    NC='\033[0m'
else
    GREEN='' ; YELLOW='' ; RED='' ; BLUE='' ; BOLD='' ; NC=''
fi

info()  { echo -e "${BLUE}[info]${NC}  $1"; }
ok()    { echo -e "${GREEN}[ok]${NC}   $1"; }
warn()  { echo -e "${YELLOW}[warn]${NC} $1"; }
err()   { echo -e "${RED}[err]${NC}  $1"; }
dry()   { echo -e "${BOLD}[dry]${NC}  $1"; }

DRY_RUN=false
FORCE=false
OVERRIDE_TERMINAL=""

usage() {
    cat <<EOF
grok-desktop installer

Options:
  --dry-run           Show what would be done without writing files
  --force             Overwrite existing launcher and icon
  --terminal NAME     Force a specific terminal (e.g. kitty, wezterm, gnome-terminal)
  --help              Show this help

Environment:
  GROK_DESKTOP_TERMINAL   Same as --terminal (takes precedence over flag)
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) DRY_RUN=true; shift ;;
        --force)   FORCE=true; shift ;;
        --terminal) OVERRIDE_TERMINAL="$2"; shift 2 ;;
        --help|-h) usage; exit 0 ;;
        *) err "Unknown option: $1"; usage; exit 1 ;;
    esac
done

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
ICON_SRC="$PROJECT_DIR/assets/grok-icon.png"

echo ""
echo -e "${BOLD}Grok Desktop Shortcut Installer${NC}"
echo -e "  Project: $PROJECT_DIR"
echo ""

# ─────────────────────────────────────────────────────────────────────────────
# 1. Locate the grok binary
# ─────────────────────────────────────────────────────────────────────────────
find_grok() {
    local candidates=(
        "$(command -v grok 2>/dev/null || true)"
        "$HOME/.local/bin/grok"
        "$HOME/.grok/bin/grok"
        "$HOME/.grok/downloads/grok-linux-x86_64"
        "/usr/local/bin/grok"
        "/usr/bin/grok"
    )
    for c in "${candidates[@]}"; do
        if [ -n "$c" ] && [ -x "$c" ]; then
            # Resolve symlinks for a stable Exec path
            readlink -f "$c" 2>/dev/null || echo "$c"
            return 0
        fi
    done
    # Fallback to the most common location even if not present yet
    echo "$HOME/.local/bin/grok"
}

GROK_BIN="$(find_grok)"
if [ -x "$GROK_BIN" ]; then
    ok "Found grok: $GROK_BIN"
else
    warn "grok binary not found at $GROK_BIN (yet)"
    info "The launcher will still be created. Make sure 'grok' is in PATH or at the path above when you run it."
fi

# ─────────────────────────────────────────────────────────────────────────────
# 2. Determine Desktop and applications directories (xdg aware)
# ─────────────────────────────────────────────────────────────────────────────
if command -v xdg-user-dir >/dev/null 2>&1; then
    DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"
else
    DESKTOP_DIR="$HOME/Desktop"
fi
APPS_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons"

ok "Desktop dir:   $DESKTOP_DIR"
ok "Applications:  $APPS_DIR"
ok "Icons:         $ICON_DIR"

# ─────────────────────────────────────────────────────────────────────────────
# 3. Install the icon (from committed asset)
# ─────────────────────────────────────────────────────────────────────────────
if [ ! -f "$ICON_SRC" ]; then
    err "Missing icon asset: $ICON_SRC"
    err "This usually means you ran the script outside the cloned repository."
    exit 1
fi

ICON_DST="$ICON_DIR/grok.png"

install_icon() {
    if [ "$DRY_RUN" = true ]; then
        dry "Would mkdir -p $ICON_DIR"
        dry "Would cp $ICON_SRC -> $ICON_DST"
        return
    fi
    mkdir -p "$ICON_DIR"
    if [ -f "$ICON_DST" ] && [ "$FORCE" = false ]; then
        info "Icon already exists at $ICON_DST (use --force to overwrite)"
    else
        cp "$ICON_SRC" "$ICON_DST"
        chmod 644 "$ICON_DST"
        ok "Installed icon: $ICON_DST"
    fi
}

install_icon

# Also try to install a couple hicolor sizes (best effort, no hard dep)
if command -v python3 >/dev/null 2>&1; then
    for sz in 256 128; do
        hdir="$HOME/.local/share/icons/hicolor/${sz}x${sz}/apps"
        if [ "$DRY_RUN" = true ]; then
            dry "Would install hicolor ${sz}x${sz} variant (if python available)"
            continue
        fi
        mkdir -p "$hdir"
        python3 -c "
from PIL import Image
import sys
try:
    im = Image.open('$ICON_SRC')
    im.resize(($sz,$sz), Image.LANCZOS).save('$hdir/grok.png')
except Exception:
    pass
" 2>/dev/null || true
    done
fi

# ─────────────────────────────────────────────────────────────────────────────
# 4. Build the .desktop file (portable + nice to use)
# ─────────────────────────────────────────────────────────────────────────────
LAUNCHER_NAME="Grok.desktop"
DESKTOP_FILE="$DESKTOP_DIR/$LAUNCHER_NAME"
APPS_FILE="$APPS_DIR/grok.desktop"

# Decide on Exec style.
# We prefer Terminal=true for maximum DE compatibility.
# Users who want custom flags can edit the .desktop afterwards.
build_exec() {
    # Always use the discovered full path when possible.
    # Terminal=true tells the DE to run this inside its preferred terminal.
    printf "%s" "$GROK_BIN"
}

EXEC_LINE="$(build_exec)"

create_desktop_file() {
    local target="$1"
    local content
    content=$(cat <<DESK
[Desktop Entry]
Version=1.0
Type=Application
Name=Grok
Comment=Grok Build TUI by xAI — terminal AI coding assistant
Exec=$EXEC_LINE
Icon=$ICON_DST
Terminal=true
Categories=Development;
StartupNotify=true
DESK
)
    if [ "$DRY_RUN" = true ]; then
        dry "Would write $target"
        echo "---- BEGIN CONTENT ----"
        echo "$content"
        echo "---- END CONTENT ----"
        return
    fi

    mkdir -p "$(dirname "$target")"
    if [ -f "$target" ] && [ "$FORCE" = false ]; then
        warn "Launcher already exists: $target (use --force to overwrite)"
    else
        printf "%s\n" "$content" > "$target"
        chmod 755 "$target"
        ok "Created: $target"
    fi
}

echo ""
info "Creating launcher(s)..."

create_desktop_file "$DESKTOP_FILE"
create_desktop_file "$APPS_FILE"

# ─────────────────────────────────────────────────────────────────────────────
# 5. Mark trusted (best effort) and refresh databases
# ─────────────────────────────────────────────────────────────────────────────
mark_trusted() {
    local f="$1"
    if [ "$DRY_RUN" = true ]; then
        dry "Would attempt to mark trusted: $f"
        return
    fi
    if command -v gio >/dev/null 2>&1; then
        gio set "$f" metadata::trusted true 2>/dev/null || true
    fi
}

if [ "$DRY_RUN" = false ]; then
    mark_trusted "$DESKTOP_FILE"
    mark_trusted "$APPS_FILE"

    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "$APPS_DIR" 2>/dev/null || true
    fi
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -q "$ICON_DIR" 2>/dev/null || true
    fi
    ok "Trust + desktop/icon caches refreshed (best effort)"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 6. Final summary + next steps
# ─────────────────────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}════════════════════════════════════════════════════${NC}"
if [ "$DRY_RUN" = true ]; then
    echo -e "${BOLD}Dry run complete.${NC} No files were written."
else
    ok "Installation complete."
fi
echo ""
echo "  Icon:      $ICON_DST"
echo "  Desktop:   $DESKTOP_FILE"
echo "  Menu:      $APPS_FILE"
echo "  Exec:      $EXEC_LINE"
echo ""
echo "  Double-click the new 'Grok' icon on your desktop."
echo "  If your DE asks about untrusted launchers, right-click → Allow Launching (once)."
echo ""
echo "  To uninstall later:"
echo "    $PROJECT_DIR/uninstall.sh"
echo ""
echo "  To customize after install:"
echo "    - Edit $DESKTOP_FILE (and the one in applications/)"
echo "    - Change Exec= if you want to pass an initial prompt: grok \"your prompt\""
echo "    - Replace the icon by copying a new PNG to $ICON_DST"
echo ""
echo "Security: This script only ever wrote to locations under your home directory."
echo "          Review the script and assets before running on any machine."
echo -e "${GREEN}════════════════════════════════════════════════════${NC}"
echo ""
