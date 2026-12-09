// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Emil Emilov
/*
    Flames for the fire state, shared by all faces. Loaded only while burning
    (Meter.qml Loader), so it costs nothing in calm or glow.
    The face says where the fire sits (emitRect, in this item's coordinates) and
    whether flames lick off an outline (ring) or rise from an area (bars, dots).
    Kept inside the widget (clip) because the panel clips anyway.
*/
import QtQuick
import QtQuick.Particles

Item {
    id: fire
    clip: true

    property rect emitRect: Qt.rect(0, height * 0.6, width, height * 0.35)
    property bool outline: false        // true: emit along an ellipse outline (ring face)
    property real flameRate: 1.0        // 0 = no flame tongues (embers only)
    property real emberRate: 1.0

    readonly property real s: height    // panel thickness drives the particle size

    ParticleSystem {
        id: sys
        anchors.fill: parent
        running: fire.visible
    }

    ImageParticle {
        system: sys
        groups: ["flame"]
        source: Qt.resolvedUrl("../images/flame.png")
        colorTable: Qt.resolvedUrl("../images/flametable.png")
        color: "white"
        alpha: 0.85
        entryEffect: ImageParticle.Fade
    }
    Emitter {
        system: sys
        group: "flame"
        enabled: fire.flameRate > 0
        x: fire.emitRect.x; y: fire.emitRect.y
        width: fire.emitRect.width; height: fire.emitRect.height
        shape: EllipseShape { fill: !fire.outline }
        emitRate: Math.max(1, (fire.outline ? 70 : 30 + fire.emitRect.width / fire.s * 25) * fire.flameRate)
        lifeSpan: fire.outline ? 420 : 520
        lifeSpanVariation: 130
        size: fire.s * (fire.outline ? 0.40 : 0.46)
        sizeVariation: fire.s * 0.10
        endSize: fire.s * 0.12
        velocity: AngleDirection {
            angle: 270; angleVariation: 12
            magnitude: fire.s * 1.0; magnitudeVariation: fire.s * 0.3
        }
        acceleration: PointDirection { y: -fire.s * 0.7; xVariation: fire.s * 0.45 }
    }

    // small sparks / embers flying higher
    ImageParticle {
        system: sys
        groups: ["ember"]
        source: Qt.resolvedUrl("../images/spark.png")
        color: "#ffd060"
        colorVariation: 0.15
        alpha: 1.0
        entryEffect: ImageParticle.Fade
    }
    Emitter {
        system: sys
        group: "ember"
        enabled: fire.emberRate > 0
        x: fire.emitRect.x; y: fire.emitRect.y
        width: fire.emitRect.width; height: fire.emitRect.height
        emitRate: Math.max(1, 10 * fire.emberRate)
        lifeSpan: 800
        lifeSpanVariation: 200
        size: Math.max(2, fire.s * 0.09)
        sizeVariation: 1
        endSize: 1
        velocity: AngleDirection {
            angle: 270; angleVariation: 28
            magnitude: fire.s * 1.4; magnitudeVariation: fire.s * 0.4
        }
    }
}
