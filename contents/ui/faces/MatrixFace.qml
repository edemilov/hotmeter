// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Emil Emilov
/*
    Matrix face: a small LED dot grid (5 wide x 6 tall) filled from the bottom by load.
    Glow: lit dots shift toward amber and get the shared halo.
    Fire: lit dots flicker like embers (own 10 fps timer, only while burning) plus sparks.
*/
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: face
    property var host: null

    readonly property int cols: 5
    readonly property int rows: 6
    readonly property real pitch: Math.max(3, Math.floor((height - 1) / rows))
    readonly property real dot: Math.max(2, pitch - 1)

    // ---- face contract (see FACES.txt) ----
    readonly property real aspect: height > 0 ? (cols * pitch + 2) / height : 0.8
    readonly property bool ownHalo: false
    readonly property bool drawsNumber: false
    readonly property bool wantsHistory: false
    readonly property rect fireRect: Qt.rect(grid.x, grid.y, grid.width, grid.height * 0.5)
    readonly property bool fireOutline: false
    readonly property real flameRate: 0          // embers only, no flame tongues
    readonly property real emberRate: 1.6

    readonly property real value: host ? host.value : 0
    readonly property int total: cols * rows
    readonly property int lit: Math.round(Math.max(0, Math.min(100, value)) / 100 * total)
    readonly property int lvl: host ? host.level : 0

    // ember flicker: random brightness per dot, refreshed at 10 fps, only in fire while visible
    property var flicker: []
    Timer {
        running: face.lvl === 2 && face.host && face.host.shown
        repeat: true
        interval: 100
        triggeredOnStart: true
        onTriggered: {
            const f = []
            for (let i = 0; i < face.total; i++) f.push(Math.random())
            face.flicker = f
        }
        onRunningChanged: if (!running) face.flicker = []
    }

    Grid {
        id: grid
        columns: face.cols
        rows: face.rows
        spacing: face.pitch - face.dot
        anchors.centerIn: parent
        Repeater {
            model: face.total
            Rectangle {
                // Grid fills top-left first; number the dots from the bottom-left instead
                readonly property int row: Math.floor(index / face.cols)
                readonly property int col: index % face.cols
                readonly property int order: (face.rows - 1 - row) * face.cols + col
                readonly property bool on: order < face.lit
                readonly property real fl: face.flicker.length ? face.flicker[order] : -1
                width: face.dot
                height: face.dot
                radius: face.dot * 0.3
                color: !on ? Kirigami.Theme.textColor
                     : fl < 0 ? (face.host ? face.host.accent : "white")
                     : fl > 0.75 ? "#ffe28a" : fl > 0.35 ? "#ff8a24" : "#d8321a"
                opacity: !on ? 0.12 : fl < 0 ? 1.0 : 0.45 + 0.55 * fl
            }
        }
    }
}
