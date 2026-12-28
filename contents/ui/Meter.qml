// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Emil Emilov
/*
    Host item shown in the panel. It owns everything the faces share:
      - eased state (calm 0 / glow 1 / fire 2), heat inside the glow band, colours
      - the pulse (a coarse Timer, only in glow/fire, only while visible)
      - glow halo for faces without their own (MultiEffect shadow, only while glowing)
      - flames (Fire.qml, loaded only while burning and visible)
      - load history for faces that want it (sampled 1/s only while shown)
      - the number column next to faces that do not draw the number themselves
    A face is a file contents/ui/faces/<Name>Face.qml; see faces/FACES.txt.
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Effects

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

Item {
    id: meter

    // ---- inputs (bound from main.qml) ---------------------------------------
    property real value: 0      // 0..100
    property int level: 0       // 0 calm, 1 glow, 2 fire
    property real heat: 0       // 0..1 inside the glow band
    property color baseColor: "white"
    property string text: ""
    property string faceName: "ring"
    property bool showNumber: true
    property string suffix: "%"
    property int glowAt: 70
    property int fireAt: 90
    property bool useFireFlames: false
    property string reloadToken: ""

    readonly property var faceFiles: ({ ring: "RingFace.qml", vu: "VuFace.qml", matrix: "MatrixFace.qml", equalizer: "EqualizerFace.qml" })
    readonly property string faceFile: faceFiles[faceName] || "RingFace.qml"

    // ---- size ------------------------------------------------------------------
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property real thick: vertical ? width : height          // panel thickness
    readonly property real gap: Math.round(thick * 0.10)
    readonly property real faceW: vertical ? thick : (face ? Math.round(thick * face.aspect) : thick)
    readonly property real faceH: vertical ? (face && face.aspect > 0 ? Math.round(thick / face.aspect) : thick) : thick
    readonly property bool numberColumn: face !== null && !face.drawsNumber && showNumber
    readonly property real numberW: (!vertical && numberColumn) ? Math.ceil(numMetrics.advanceWidth) + gap : 0
    readonly property real numberH: (vertical && numberColumn) ? Math.ceil(numMetrics.height) + gap : 0
    readonly property real totalW: faceW + numberW + gap
    readonly property real totalH: faceH + numberH + gap

    Layout.minimumWidth: vertical ? Kirigami.Units.iconSizes.small : totalW
    Layout.preferredWidth: vertical ? -1 : totalW
    Layout.maximumWidth: vertical ? Infinity : totalW
    Layout.minimumHeight: vertical ? totalH : Kirigami.Units.iconSizes.small
    Layout.preferredHeight: vertical ? totalH : -1
    Layout.maximumHeight: vertical ? totalH : Infinity

    // ---- visibility / cost gates ---------------------------------------------------
    readonly property bool shown: visible && Window.window !== null && Window.window.visible
    readonly property bool animate: shown && level > 0

    // ---- colours -----------------------------------------------------------------
    readonly property color amber: "#ffb030"
    readonly property color fireRed: "#ff2a1a"
    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t)
    }

    // eased state: 0 calm .. 1 glow .. 2 fire
    property real stateEase: level
    Behavior on stateEase { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    property real heatEase: level > 0 ? heat : 0
    Behavior on heatEase { NumberAnimation { duration: 500; easing.type: Easing.OutQuad } }

    // main accent colour: base colour in calm, amber with heat, red-orange in fire
    readonly property color accent: stateEase <= 1
        ? mix(baseColor, amber, Math.min(1, stateEase) * (0.35 + 0.65 * heatEase))
        : mix(amber, fireRed, stateEase - 1)
    readonly property color haloColor: stateEase <= 1 ? amber : mix(amber, fireRed, stateEase - 1)
    // 0..1 strength of the glow, grows inside the glow band, full in fire
    readonly property real glowStrength: Math.min(1, stateEase) * (0.45 + 0.55 * Math.max(heatEase, stateEase - 1))

    // ---- pulse -----------------------------------------------------------------------
    // A coarse Timer on purpose: an Animation would re-render the whole panel at the
    // monitor refresh rate (165 Hz here). 12 fps (glow) / 25 fps (fire) is plenty.
    property real pulse: 1      // 0.55 .. 1
    property real phase: 0
    Timer {
        running: meter.animate
        repeat: true
        interval: meter.level === 2 ? 50 : 83
        readonly property real period: meter.level === 2 ? 950 : 2600
        onTriggered: {
            meter.phase = (meter.phase + interval / period) % 1
            meter.pulse = 0.775 + 0.225 * Math.cos(meter.phase * 2 * Math.PI)
        }
        onRunningChanged: if (!running) { meter.pulse = 1; meter.phase = 0 }
    }

    // ---- history (only for faces that want it, only while shown) ----------------------
    readonly property int historySize: 30
    property var history: []
    Timer {
        running: meter.shown && meter.face !== null && meter.face.wantsHistory
        repeat: true
        interval: 1000
        triggeredOnStart: true
        onTriggered: {
            const h = meter.history.slice()
            if (h.length === 0)
                for (let i = 0; i < meter.historySize - 1; i++) h.push(meter.value)
            h.push(meter.value)
            while (h.length > meter.historySize) h.shift()
            meter.history = h
        }
    }

    // ---- face ------------------------------------------------------------------------
    property Item face: faceLoader.item
    Loader {
        id: faceLoader
        x: meter.vertical ? (meter.width - meter.faceW) / 2 : meter.gap / 2
        y: meter.vertical ? meter.gap / 2 : 0
        width: meter.faceW
        height: meter.faceH
        source: Qt.resolvedUrl("faces/" + meter.faceFile) + meter.reloadToken
        onLoaded: item.host = meter

        // glow for faces without their own halo; the layer exists only while glowing
        layer.enabled: meter.face !== null && !meter.face.ownHalo && meter.stateEase > 0.01
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: meter.haloColor
            shadowBlur: 1.0
            blurMax: Math.round(meter.thick * 0.35)
            shadowScale: 1.0
            shadowOpacity: Math.min(1, meter.glowStrength * (0.55 + 0.45 * meter.pulse) * 1.3)
            brightness: 0.12 * meter.glowStrength
        }
    }

    // ---- alert effect (only while >= fireAt and visible) ---------------------------------
    // Lightweight RedPulse.qml by default (0 particles, 0 165 Hz redraws);
    // Fire.qml particles only when opted in via useFireFlames.
    Loader {
        id: fireLoader
        x: faceLoader.x
        y: faceLoader.y
        width: faceLoader.width
        height: faceLoader.height
        active: meter.level === 2 && meter.shown && meter.face !== null && (!meter.useFireFlames || meter.face.flameRate > 0 || meter.face.emberRate > 0)
        source: Qt.resolvedUrl(meter.useFireFlames ? "Fire.qml" : "RedPulse.qml") + meter.reloadToken
        opacity: Math.max(0, meter.stateEase - 1)
        onLoaded: {
            item.emitRect = Qt.binding(() => meter.face ? meter.face.fireRect : Qt.rect(0, 0, 0, 0))
            item.outline = Qt.binding(() => meter.face ? meter.face.fireOutline : false)
            if (meter.useFireFlames) {
                item.flameRate = Qt.binding(() => meter.face ? meter.face.flameRate : 1)
                item.emberRate = Qt.binding(() => meter.face ? meter.face.emberRate : 1)
            } else {
                item.phase = Qt.binding(() => meter.phase)
                item.pulse = Qt.binding(() => meter.pulse)
            }
        }
    }

    // faces that draw their own number put it here, above the flames
    readonly property Item overlay: overlayItem
    Item {
        id: overlayItem
        x: faceLoader.x
        y: faceLoader.y
        width: faceLoader.width
        height: faceLoader.height
    }

    // ---- number column ------------------------------------------------------------------
    TextMetrics {
        id: numMetrics
        // always measured bold so the width does not jump when the state changes
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: numberText.font.pixelSize
        font.bold: true
        text: String(meter.text).length > ("100" + meter.suffix).length ? meter.text : ("100" + meter.suffix)
    }
    Text {
        id: numberText
        visible: meter.numberColumn
        x: meter.vertical ? 0 : (faceLoader.x + faceLoader.width + meter.gap)
        y: meter.vertical ? (faceLoader.y + faceLoader.height + meter.gap) : 0
        width: meter.vertical ? meter.width : Math.max(0, meter.numberW - meter.gap)
        height: meter.vertical ? Math.max(0, meter.numberH - meter.gap) : meter.thick
        horizontalAlignment: meter.vertical ? Text.AlignHCenter : Text.AlignLeft
        verticalAlignment: Text.AlignVCenter
        text: meter.text
        color: meter.level === 2 ? "white" : (meter.level === 1 ? meter.mix(Kirigami.Theme.textColor, meter.amber, 0.55) : Kirigami.Theme.textColor)
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: Math.round(meter.thick * 0.38)
        font.bold: meter.level > 0
        style: meter.level === 2 ? Text.Outline : Text.Normal
        styleColor: Qt.rgba(0.3, 0.02, 0, 0.9)
    }
}
