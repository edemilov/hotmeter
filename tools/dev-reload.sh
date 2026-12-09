#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# SPDX-FileCopyrightText: 2026 Emil Emilov
# Make plasmashell load fresh QML for every Hot Meter, no restart.
#   tools/dev-reload.sh             all panels
#   tools/dev-reload.sh <panel-id>  one panel only
# (main.qml itself stays cached until plasmashell restarts; everything below it reloads.)
set -euo pipefail
PANEL=${1:-}
case $PANEL in *[!0-9]*) echo "panel id must be a number"; exit 1;; esac
if [ -n "$PANEL" ]; then PS="[panelById($PANEL)]"; else PS="panels()"; fi
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
var ps=$PS; var n=0; var r=$(date +%s)%100000;
for (var j=0;j<ps.length;j++){ if(!ps[j]) continue; var w=ps[j].widgets();
for (var i=0;i<w.length;i++) if (w[i].type=='org.edemilov.hotmeter'){ w[i].currentConfigGroup=['General']; w[i].writeConfig('devReload', r); n++; } }
print('reloaded '+n);"
