// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Emil Emilov
/*
    VU face: one vertical LED-segment bar filling from the bottom,
    green (low) -> amber -> red (top). In fire the top lit segments flash
    and flames rise off the top of the bar.
*/
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: face
    property var host: null

    // ---- face contract (see FACES.txt) ----
    readonly property real aspect: 0.42
    readonly property bool ownHalo: false
    readonly property bool drawsNumber: false
    readonly property bool wantsHistory: false
    // flames come off the upper part of the bar
    readonly property rect fireRect: Qt.rect(bar.x - 1, bar.y, bar.width + 2, bar.height * 0.35)
    readonly property bool fireOutline: false
    readonly property real flameRate: 0.8
    readonly property real emberRate: 0.8

    readonly property int segments: Math.max(5, Math.min(12, Math.floor((height - 4) / 3.4)))
    readonly property real value: host ? host.value : 0
    readonly property int lit: Math.round(Math.max(0, Math.min(100, value)) / 100 * segments)
    readonly property int lvl: host ? host.level : 0
    // flash on the fast fire pulse: on/off rather than a fade, like a clipping LED
    readonly property bool flashOn: !host || host.pulse > 0.78

    function segColor(i) {
        const f = (i + 1) / segments
        if (f > 0.85) return "#ff3b2f"
        if (f > 0.6) return "#ffb020"
        return "#4cd964"
    }

    Column {
        id: bar
        width: Math.round(face.width * 0.62)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        readonly property real segH: Math.max(1, (face.height - 4 - (face.segments - 1) * spacing) / face.segments)
        height: face.segments * segH + (face.segments - 1) * spacing

        Repeater {
            model: face.segments
            Rectangle {
                // Column is top-down; segment 0 is the bottom one
                readonly property int seg: face.segments - 1 - index
                readonly property bool on: seg < face.lit
                readonly property bool topLit: on && seg >= face.lit - 2
                width: bar.width
                height: bar.segH
                radius: Math.min(1.5, height / 3)
                color: face.segColor(seg)
                opacity: !on ? 0.13
                    : (face.lvl === 2 && topLit && !face.flashOn) ? 0.30
                    : 1.0
            }
        }
    }
}
