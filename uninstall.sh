#!/bin/bash
# grok-desktop uninstaller
# Removes the desktop shortcut, menu entry, and icon we installed.
# Does NOT remove grok itself or any of your projects.

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'

ok()   { echo -e "${GREEN}[ok]${NC} $1"; }
warn() { echo -e "${YELLOW}[warn]${NC} $1"; }
ask()  { echo -en "${BOLD}$1${NC}"; }

echo ""
echo -e "${BOLD}Grok Desktop — Uninstaller${NC}"
echo ""

# Determine locations the same way the installer did
if command -v xdg-user-dir >/dev/null 2>&1; then
    DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"
else
    DESKTOP_DIR="$HOME/Desktop"
fi
APPS_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons"

DESKTOP_FILE="$DESKTOP_DIR/Grok.desktop"
APPS_FILE="$APPS_DIR/grok.desktop"
ICON_FILE="$ICON_DIR/grok.png"

# Also clean common hicolor locations we may have written
HICOLOR_SIZES=(32 48 64 128 256)
HICOLOR_FILES=()
for sz in "${HICOLOR_SIZES[@]}"; do
    HICOLOR_FILES+=("$HOME/.local/share/icons/hicolor/${sz}x${sz}/apps/grok.png")
done

echo "The following will be removed if present:"
echo "  $DESKTOP_FILE"
echo "  $APPS_FILE"
echo "  $ICON_FILE"
for f in "${HICOLOR_FILES[@]}"; do echo "  $f"; done
echo ""

ask "Proceed with removal? [y/N] "
read -r REPLY
if [[ ! "$REPLY" =~ ^[Yy] ]]; then
    echo "Aborted."
    exit 0
fi

removed=0
for f in "$DESKTOP_FILE" "$APPS_FILE" "$ICON_FILE" "${HICOLOR_FILES[@]}"; do
    if [ -f "$f" ]; then
        rm -f "$f"
        echo "  removed: $f"
        removed=$((removed+1))
    fi
done

if [ "$removed" -eq 0 ]; then
    warn "Nothing to remove. No Grok desktop files were found in expected locations."
else
    ok "Removed $removed file(s)."
fi

# Refresh caches (best effort)
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$APPS_DIR" 2>/dev/null || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -q "$ICON_DIR" 2>/dev/null || true
fi

echo ""
ok "Uninstall finished."
echo "  Your grok binary and projects were left untouched."
echo "  To completely remove this directory later:  rm -rf $(cd "$(dirname "$0")" && pwd)"
echo ""
