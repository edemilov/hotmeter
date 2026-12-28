// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Emil Emilov
/*
    Lightweight red pulse waves for the >= fireAt alert state.
    Driven purely by Meter.qml's coarse Timer (no QtQuick.Particles,
    no PNG textures, no 165 Hz per-frame redraws).
*/
import QtQuick

Item {
    id: pulseFx
    clip: true

    property rect emitRect: Qt.rect(0, 0, width, height)
    property bool outline: false
    property real phase: 0.0        // 0..1 from Meter.qml coarse Timer
    property real pulse: 1.0        // 0.55..1.0 from Meter.qml coarse Timer
    property color pulseColor: "#ff2418"

    // Two staggered expanding rings (0.0 and 0.5 phase offset)
    readonly property real p1: phase
    readonly property real p2: (phase + 0.5) % 1.0
    readonly property real pad: Math.max(2, Math.min(width, height) * 0.12)

    Rectangle {
        readonly property real expand: pulseFx.p1 * pulseFx.pad
        x: pulseFx.emitRect.x - expand
        y: pulseFx.emitRect.y - expand
        width: Math.max(2, pulseFx.emitRect.width + expand * 2)
        height: Math.max(2, pulseFx.emitRect.height + expand * 2)
        radius: pulseFx.outline ? Math.min(width, height) / 2 : Math.max(3, Math.min(width, height) * 0.22)
        color: "transparent"
        border.width: Math.max(1.5, Math.min(pulseFx.width, pulseFx.height) * 0.07 * (1.0 - 0.5 * pulseFx.p1))
        border.color: pulseFx.pulseColor
        opacity: Math.max(0, 0.85 * (1.0 - pulseFx.p1))
    }

    Rectangle {
        readonly property real expand: pulseFx.p2 * pulseFx.pad
        x: pulseFx.emitRect.x - expand
        y: pulseFx.emitRect.y - expand
        width: Math.max(2, pulseFx.emitRect.width + expand * 2)
        height: Math.max(2, pulseFx.emitRect.height + expand * 2)
        radius: pulseFx.outline ? Math.min(width, height) / 2 : Math.max(3, Math.min(width, height) * 0.22)
        color: "transparent"
        border.width: Math.max(1.5, Math.min(pulseFx.width, pulseFx.height) * 0.06 * (1.0 - 0.5 * pulseFx.p2))
        border.color: "#ff5a36"
        opacity: Math.max(0, 0.65 * (1.0 - pulseFx.p2))
    }

    // Subtle crimson core heartbeat inside the emit area
    Rectangle {
        x: pulseFx.emitRect.x
        y: pulseFx.emitRect.y
        width: pulseFx.emitRect.width
        height: pulseFx.emitRect.height
        radius: pulseFx.outline ? Math.min(width, height) / 2 : Math.max(2, Math.min(width, height) * 0.2)
        color: pulseFx.pulseColor
        opacity: 0.10 + 0.16 * Math.max(0, pulseFx.pulse - 0.55) / 0.45
    }
}
