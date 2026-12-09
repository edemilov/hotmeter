#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# SPDX-FileCopyrightText: 2026 Emil Emilov
# Example: install Hot Meter on another machine over ssh and replace the 4 stock
# System Monitor pie charts on one of its panels.
#
#   tools/remote-rollout.sh <host> <panel-id> [remote-repo-path]
#
#   <host>              ssh target (user@host or an ~/.ssh/config alias; key login, no password prompt)
#   <panel-id>          Plasma panel containment id on that machine (see README, "Find the panel id")
#   [remote-repo-path]  where this repo is on the remote machine; default: the same path as here
#                       (a shared network folder mounted at the same place on both machines)
#
# It backs up the remote panel config once (.bak-<date>-before-hotmeter), runs install.sh there
# (symlink install), applies tools/apply-panel.js to the panel and takes a screenshot.
set -euo pipefail
[ $# -ge 2 ] || { sed -n '4,15p' "$0"; exit 1; }
H=$1
PANEL=$2
HERE="$(cd "$(dirname "$0")/.." && pwd)"
R=${3:-$HERE}
case $PANEL in *[!0-9]*) echo "panel id must be a number"; exit 1;; esac
SSH="ssh -o BatchMode=yes -o ConnectTimeout=5 $H"
QR=$(printf '%q' "$R")
ENVS='export XDG_RUNTIME_DIR=/run/user/$(id -u); export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus'
$SSH "hostname; test -f $QR/metadata.json && echo 'repo ok' || { echo 'repo not found at '$QR; exit 1; }"
$SSH 'cfg=~/.config/plasma-org.kde.plasma.desktop-appletsrc; b=$cfg.bak-$(date +%Y%m%d)-before-hotmeter; [ -e "$b" ] || cp -p "$cfg" "$b"; ls -la "$b"'
$SSH "$QR/install.sh"
JS=$(sed "s/__PANEL__/$PANEL/" "$HERE/tools/apply-panel.js")
$SSH "$ENVS; qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript $(printf '%q' "$JS")"
sleep 12
$SSH "grep -A1 '^\[Containments\]\[$PANEL\]\[General\]' ~/.config/plasma-org.kde.plasma.desktop-appletsrc" || true
# Screenshot: the Wayland socket name differs between machines (wayland-0, wayland-1, ...), so look it up.
OUT="${TMPDIR:-/tmp}/hotmeter-remote.png"
if $SSH "$ENVS; export WAYLAND_DISPLAY=\$(basename \$(ls \$XDG_RUNTIME_DIR/wayland-[0-9] 2>/dev/null | head -1)); spectacle -b -n -f -o /tmp/hotmeter-remote.png 2>/dev/null" \
   && scp -q "$H:/tmp/hotmeter-remote.png" "$OUT"; then
    echo "screenshot: $OUT"
else
    echo "remote screenshot not captured"
fi
