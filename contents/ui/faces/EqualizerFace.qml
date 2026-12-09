// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Emil Emilov
/*
    Equalizer face: the last ~30 s of load as a row of bars (newest on the right).
    History is sampled 1/s by the host only while the face is shown. Each bar is
    coloured by its own value (base colour, amber over glowAt, red over fireAt).
    The newest bar bounces in; nothing else animates in calm.
*/
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: face
    property var host: null

    readonly property int count: host ? host.historySize : 30
    readonly property real pitch: Math.max(3, Math.round(height / 10))
    readonly property real barW: Math.max(1, pitch - 1)

    // ---- face contract (see FACES.txt) ----
    readonly property real aspect: height > 0 ? (count * pitch + 1) / height : 2.6
    readonly property bool ownHalo: false
    readonly property bool drawsNumber: false
    readonly property bool wantsHistory: true
    // flames over the recent half of the strip (the part that is actually hot)
    readonly property rect fireRect: Qt.rect(width * 0.45, height * 0.55, width * 0.55, height * 0.4)
    readonly property bool fireOutline: false
    readonly property real flameRate: 1.0
    readonly property real emberRate: 1.2

    readonly property real usableH: height - 4
    readonly property int lvl: host ? host.level : 0

    // faint baseline so the strip reads as one object even when idle
    Rectangle {
        x: 0; width: parent.width; height: 1
        y: face.height - 2
        color: Kirigami.Theme.textColor
        opacity: 0.15
    }

    Repeater {
        model: face.count
        Rectangle {
            readonly property real v: face.host && face.host.history.length > index ? face.host.history[index] : 0
            readonly property bool newest: index === face.count - 1
            x: index * face.pitch
            width: face.barW
            height: Math.max(1, Math.round(face.usableH * Math.min(100, v) / 100))
            y: face.height - 2 - height
            radius: Math.min(1, width / 2)
            color: !face.host ? "white"
                 : v >= face.host.fireAt ? face.host.fireRed
                 : v >= face.host.glowAt ? face.host.amber
                 : face.host.baseColor
            // older bars fade a little so the strip reads left->right as time
            opacity: 0.45 + 0.55 * (index + 1) / face.count
            Behavior on height {
                enabled: newest
                NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
            }
        }
    }
}
