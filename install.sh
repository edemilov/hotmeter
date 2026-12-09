#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# SPDX-FileCopyrightText: 2026 Emil Emilov
# Hot Meter: link (default) or copy the widget into the local Plasma plasmoid folder.
#   ./install.sh          symlink ~/.local/share/plasma/plasmoids/org.edemilov.hotmeter -> this folder
#   ./install.sh --copy   plain copy (rsync) instead, for machines where the share may be missing at login
# A running plasmashell keeps already loaded QML in memory; new instances use the new files.
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/.local/share/plasma/plasmoids/org.edemilov.hotmeter"
mkdir -p "$(dirname "$DEST")"
if [ -e "$DEST" ] || [ -L "$DEST" ]; then
    if [ -L "$DEST" ]; then rm "$DEST"; else mv "$DEST" "$DEST.bak-$(date +%Y%m%d-%H%M%S)"; fi
fi
if [ "${1:-}" = "--copy" ]; then
    rsync -a --delete --exclude .git "$SRC/" "$DEST/"
    echo "copied to $DEST"
else
    ln -s "$SRC" "$DEST"
    echo "linked $DEST -> $SRC"
fi
