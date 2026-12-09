// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Emil Emilov
/*
    Ring face: the original look (ring + number inside) with its own radial halo.
*/
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

Item {
    id: face
    property var host: null

    // ---- face contract (see FACES.txt) ----
    readonly property real aspect: 1.0
    readonly property bool ownHalo: true
    readonly property bool drawsNumber: true
    readonly property bool wantsHistory: false
    readonly property rect fireRect: Qt.rect((width - ringD) / 2, (height - ringD) / 2, ringD, ringD)
    readonly property bool fireOutline: true
    readonly property real flameRate: 1.0
    readonly property real emberRate: 1.0

    readonly property real side: Math.min(width, height)
    readonly property real ringD: Math.round(side * 0.80)
    readonly property real stroke: Math.max(2, Math.round(side * 0.085))

    // halo: grows with the value inside the glow band, full in fire, pulses
    Shape {
        id: halo
        anchors.centerIn: parent
        width: face.side
        height: face.side
        visible: face.host && face.host.stateEase > 0.01
        opacity: face.host ? face.host.glowStrength * (0.55 + 0.45 * face.host.pulse) : 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: halo.width / 2; centerY: halo.height / 2
                focalX: centerX; focalY: centerY
                centerRadius: halo.width / 2
                focalRadius: 0
                GradientStop { position: 0.0;  color: Qt.alpha(face.host ? face.host.haloColor : "orange", 0.0) }
                GradientStop { position: 0.55; color: Qt.alpha(face.host ? face.host.haloColor : "orange", 0.25) }
                GradientStop { position: 0.78; color: Qt.alpha(face.host ? face.host.haloColor : "orange", 0.95) }
                GradientStop { position: 1.0;  color: Qt.alpha(face.host ? face.host.haloColor : "orange", 0.0) }
            }
            PathAngleArc {
                centerX: halo.width / 2; centerY: halo.height / 2
                radiusX: halo.width / 2; radiusY: halo.height / 2
                startAngle: 0; sweepAngle: 360
            }
        }
    }

    Shape {
        id: ring
        anchors.centerIn: parent
        width: face.ringD
        height: face.ringD
        preferredRendererType: Shape.CurveRenderer
        readonly property real r: (width - face.stroke) / 2

        ShapePath {
            strokeWidth: face.stroke
            strokeColor: Qt.alpha(Kirigami.Theme.textColor, 0.13)
            fillColor: face.host && face.host.level === 2 ? Qt.rgba(0.18, 0.04, 0.02, 0.85) : Qt.alpha(Kirigami.Theme.backgroundColor, 0.55)
            PathAngleArc {
                centerX: ring.width / 2; centerY: ring.height / 2
                radiusX: ring.r; radiusY: ring.r
                startAngle: 0; sweepAngle: 360
            }
        }
        ShapePath {
            strokeWidth: face.stroke
            strokeColor: face.host ? face.host.accent : "white"
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: ring.width / 2; centerY: ring.height / 2
                radiusX: ring.r; radiusY: ring.r
                startAngle: -90
                sweepAngle: Math.max(0.5, Math.min(100, face.host ? face.host.value : 0)) * 3.6
            }
        }
    }

    // number sits in the host overlay so it stays above the flames
    Text {
        parent: face.host ? face.host.overlay : face
        anchors.centerIn: parent
        width: face.ringD - face.stroke * 2
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: face.host ? face.host.text : ""
        readonly property int lvl: face.host ? face.host.level : 0
        color: lvl === 2 ? "white" : Kirigami.Theme.textColor
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: Math.round(face.ringD * 0.40)
        font.bold: lvl > 0
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 6
        style: lvl > 0 ? Text.Outline : Text.Normal
        styleColor: Qt.rgba(0, 0, 0, 0.85)
        renderType: lvl > 0 ? Text.QtRendering : Text.NativeRendering
    }
}
