#!/bin/bash
# verify.sh — Check that the files you have match the expected checksums.
# Run this after cloning (or after downloading a release tarball) to confirm
# the code has not been tampered with.
#
# Usage:
#   ./verify.sh
#   ./verify.sh --strict   # fail if any file listed in SHA256SUMS is missing

set -euo pipefail

STRICT=false
if [[ "${1:-}" == "--strict" ]]; then
    STRICT=true
fi

if [ ! -f SHA256SUMS ]; then
    echo "ERROR: SHA256SUMS not found in current directory."
    exit 1
fi

echo "Verifying checksums against SHA256SUMS..."
if sha256sum -c SHA256SUMS; then
    echo "✓ All listed files match their recorded checksums."
else
    echo "✗ Checksum mismatch detected!"
    exit 1
fi

if [ "$STRICT" = true ]; then
    echo ""
    echo "Strict mode: checking that every listed file exists..."
    while read -r sum file; do
        if [ ! -f "$file" ]; then
            echo "MISSING (strict): $file"
            exit 1
        fi
    done < SHA256SUMS
    echo "✓ All expected files are present."
fi

echo ""
echo "Tip: You can also run:"
echo "    sha256sum -c <(curl -fsSL https://raw.githubusercontent.com/spanklitch/grok-desktop/main/SHA256SUMS)"
echo ""
echo "Always review install.sh yourself before executing."
