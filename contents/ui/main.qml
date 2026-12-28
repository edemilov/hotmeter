// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Emil Emilov
/*
    Hot Meter: a ring meter for one ksystemstats sensor.
    calm  (< glowAt):  ring + number, nothing animates
    glow  (glowAt..):  soft halo that grows with the value, slow pulse, colour shifts to amber
    fire  (>= fireAt): rising flames + fast red/orange pulse
    Hysteresis keeps it from flickering at the thresholds.
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    // ---- value -------------------------------------------------------------
    Sensors.Sensor {
        id: sensor
        sensorId: root.cfg.sensorId
        enabled: !root.cfg.demoEnabled
    }

    readonly property bool sensorOk: cfg.demoEnabled || (sensor.sensorId !== "" && sensor.status === Sensors.Sensor.Ready)
    readonly property real rawValue: cfg.demoEnabled ? cfg.demoValue : (Number(sensor.value) || 0)
    readonly property real maxValue: Math.max(1, cfg.maxValue)
    // 0..100 scale used for the thresholds
    readonly property real value: Math.max(0, Math.min(100, rawValue * 100 / maxValue))

    // ---- state with hysteresis ----------------------------------------------
    // 0 = calm, 1 = glow, 2 = fire
    property int level: 0

    function updateLevel() {
        const v = value, g = cfg.glowAt, f = Math.max(g, cfg.fireAt), h = Math.max(0, cfg.hysteresis)
        const gExit = Math.max(0, g - h), fExit = Math.max(0, f - h)
        let l = level
        if (l === 0) {
            if (v >= f) l = 2
            else if (v >= g) l = 1
        } else if (l === 1) {
            if (v >= f) l = 2
            else if (v < gExit || (gExit === 0 && v <= 0)) l = 0
        } else {
            if (v < fExit || (fExit === 0 && v <= 0)) l = (v < gExit || (gExit === 0 && v <= 0)) ? 0 : 1
        }
        level = l
    }
    onValueChanged: updateLevel()
    Connections {
        target: root.cfg
        function onGlowAtChanged() { root.updateLevel() }
        function onFireAtChanged() { root.updateLevel() }
        function onHysteresisChanged() { root.updateLevel() }
    }
    Component.onCompleted: updateLevel()

    // 0..1 how far into the glow band (drives halo size / colour)
    readonly property real heat: Math.max(0, Math.min(1, (value - cfg.glowAt) / Math.max(1, cfg.fireAt - cfg.glowAt)))

    function parseColor(s, fallback) {
        const p = String(s).split(",").map(Number)
        if (p.length >= 3 && p.every(n => !isNaN(n)))
            return Qt.rgba(p[0] / 255, p[1] / 255, p[2] / 255, 1)
        return fallback
    }
    readonly property color baseColor: parseColor(cfg.baseColor, Kirigami.Theme.highlightColor)

    function displayText() {
        if (!sensorOk) return "–"
        return Math.round(rawValue) + cfg.suffix
    }

    // ---- tooltip / plasmoid --------------------------------------------------
    Plasmoid.title: cfg.label
    toolTipMainText: cfg.label
    toolTipSubText: {
        if (!sensorOk) return i18n("Sensor not available: %1", cfg.sensorId)
        let t = (Math.round(rawValue * 10) / 10) + cfg.tooltipUnit
        if (cfg.demoEnabled) t += "  (demo)"
        if (level === 2) t += "  — very high"
        else if (level === 1) t += "  — high"
        return t
    }
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: compactRepresentation

    // Meter.qml (and the faces) are loaded by URL. "devReload" is a hidden config number:
    // bumping it makes plasmashell load fresh copies of the QML files without a restart.
    readonly property string reloadToken: cfg.devReload > 0 ? "?r=" + cfg.devReload : ""

    compactRepresentation: Loader {
        id: meterLoader
        source: Qt.resolvedUrl("Meter.qml") + root.reloadToken
        Layout.minimumWidth: item ? item.Layout.minimumWidth : 0
        Layout.preferredWidth: item ? item.Layout.preferredWidth : -1
        Layout.maximumWidth: item ? item.Layout.maximumWidth : -1
        Layout.minimumHeight: item ? item.Layout.minimumHeight : 0
        Layout.preferredHeight: item ? item.Layout.preferredHeight : -1
        Layout.maximumHeight: item ? item.Layout.maximumHeight : -1
        onLoaded: {
            item.value = Qt.binding(() => root.value)
            item.level = Qt.binding(() => root.level)
            item.heat = Qt.binding(() => root.heat)
            item.baseColor = Qt.binding(() => root.baseColor)
            item.text = Qt.binding(() => root.displayText())
            item.faceName = Qt.binding(() => root.cfg.face)
            item.showNumber = Qt.binding(() => root.cfg.showNumber)
            item.suffix = Qt.binding(() => root.cfg.suffix)
            item.glowAt = Qt.binding(() => root.cfg.glowAt)
            item.fireAt = Qt.binding(() => root.cfg.fireAt)
            item.useFireFlames = Qt.binding(() => Boolean(root.cfg.useFireFlames))
            item.reloadToken = Qt.binding(() => root.reloadToken)
        }
    }
    fullRepresentation: Item {}
}
