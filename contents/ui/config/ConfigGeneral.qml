// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 2026 Emil Emilov
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQControls

KCM.SimpleKCM {
    id: page

    property alias cfg_sensorId: sensorField.text
    property alias cfg_label: labelField.text
    property alias cfg_suffix: suffixField.text
    property alias cfg_tooltipUnit: unitField.text
    property string cfg_baseColor
    property alias cfg_glowAt: glowSpin.value
    property alias cfg_fireAt: fireSpin.value
    property alias cfg_useFireFlames: fireFlamesCheck.checked
    property alias cfg_hysteresis: hystSpin.value
    property alias cfg_maxValue: maxSpin.value
    property string cfg_face
    property alias cfg_showNumber: numberCheck.checked
    property int cfg_devReload
    property alias cfg_demoEnabled: demoCheck.checked
    property alias cfg_demoValue: demoSpin.value

    // defaults the config dialog passes in (unused, declared to silence warnings)
    property string cfg_sensorIdDefault
    property string cfg_labelDefault
    property string cfg_suffixDefault
    property string cfg_tooltipUnitDefault
    property string cfg_baseColorDefault
    property int cfg_glowAtDefault
    property int cfg_fireAtDefault
    property bool cfg_useFireFlamesDefault
    property int cfg_hysteresisDefault
    property int cfg_maxValueDefault
    property string cfg_faceDefault
    property bool cfg_showNumberDefault
    property int cfg_devReloadDefault
    property bool cfg_demoEnabledDefault
    property int cfg_demoValueDefault

    readonly property var presets: [
        { name: i18n("GPU usage"),        sensor: "gpu/gpu0/usage",               label: "GPU",             suffix: "%", unit: "%",   color: "240,170,90",  face: "equalizer" },
        { name: i18n("Memory usage"),     sensor: "memory/physical/usedPercent",  label: "Memory Usage",    suffix: "%", unit: "%",   color: "61,174,233",  face: "matrix" },
        { name: i18n("CPU usage"),        sensor: "cpu/all/usage",                label: "CPU",             suffix: "%", unit: "%",   color: "120,190,140", face: "equalizer" },
        { name: i18n("CPU temperature"),  sensor: "cpu/all/maximumTemperature",   label: "CPU Temperature", suffix: "°", unit: " °C", color: "230,110,110", face: "matrix" },
        { name: i18n("GPU temperature"),  sensor: "gpu/gpu0/temperature",         label: "GPU Temperature", suffix: "°", unit: " °C", color: "240,130,90",  face: "matrix" }
    ]

    function toColor(s) {
        const p = String(s).split(",").map(Number)
        return p.length >= 3 ? Qt.rgba(p[0] / 255, p[1] / 255, p[2] / 255, 1) : "white"
    }
    function fromColor(c) {
        return Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255)
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: presetBox
            Kirigami.FormData.label: i18n("Preset:")
            model: [i18n("Choose to fill the fields…")].concat(page.presets.map(p => p.name))
            onActivated: index => {
                if (index < 1) return
                const p = page.presets[index - 1]
                sensorField.text = p.sensor
                labelField.text = p.label
                suffixField.text = p.suffix
                unitField.text = p.unit
                page.cfg_baseColor = p.color
                page.cfg_face = p.face
                currentIndex = 0
            }
        }
        QQC2.TextField {
            id: sensorField
            Kirigami.FormData.label: i18n("Sensor id:")
            Layout.minimumWidth: Kirigami.Units.gridUnit * 16
        }
        QQC2.TextField {
            id: labelField
            Kirigami.FormData.label: i18n("Name (tooltip):")
        }
        QQC2.TextField {
            id: suffixField
            Kirigami.FormData.label: i18n("Suffix in ring:")
            Layout.maximumWidth: Kirigami.Units.gridUnit * 4
        }
        QQC2.TextField {
            id: unitField
            Kirigami.FormData.label: i18n("Unit in tooltip:")
            Layout.maximumWidth: Kirigami.Units.gridUnit * 4
        }
        QQC2.ComboBox {
            id: faceBox
            Kirigami.FormData.label: i18n("Face:")
            textRole: "text"
            valueRole: "value"
            model: [
                { text: i18n("Ring (number inside)"), value: "ring" },
                { text: i18n("VU bar (LED segments)"), value: "vu" },
                { text: i18n("Matrix dots"), value: "matrix" },
                { text: i18n("Equalizer (last 30 s)"), value: "equalizer" }
            ]
            currentIndex: Math.max(0, indexOfValue(page.cfg_face))
            onActivated: page.cfg_face = currentValue
        }
        QQC2.CheckBox {
            id: numberCheck
            Kirigami.FormData.label: i18n("Number:")
            text: i18n("Show the value next to bar, dot and equalizer faces")
        }
        KQControls.ColorButton {
            Kirigami.FormData.label: i18n("Ring colour:")
            color: page.toColor(page.cfg_baseColor)
            onAccepted: c => page.cfg_baseColor = page.fromColor(c)
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Effects") }

        QQC2.SpinBox {
            id: glowSpin
            Kirigami.FormData.label: i18n("Glow from:")
            from: 1; to: 100
        }
        QQC2.SpinBox {
            id: fireSpin
            Kirigami.FormData.label: i18n("Alert / fire from:")
            from: 1; to: 100
        }
        QQC2.CheckBox {
            id: fireFlamesCheck
            Kirigami.FormData.label: i18n("Alert style:")
            text: i18n("Use flame particles instead of red pulse (higher GPU/RAM)")
        }
        QQC2.SpinBox {
            id: hystSpin
            Kirigami.FormData.label: i18n("Hysteresis:")
            from: 0; to: 20
        }
        QQC2.SpinBox {
            id: maxSpin
            Kirigami.FormData.label: i18n("Full ring at:")
            from: 1; to: 100000
        }
        QQC2.Label {
            text: i18n("Thresholds use the 0–100 scale of the ring (percent, or °C when full ring is 100).")
            wrapMode: Text.WordWrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            opacity: 0.7
        }

        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: i18n("Testing") }

        QQC2.CheckBox {
            id: demoCheck
            Kirigami.FormData.label: i18n("Demo mode:")
            text: i18n("Show a fixed value instead of the sensor")
        }
        QQC2.SpinBox {
            id: demoSpin
            Kirigami.FormData.label: i18n("Demo value:")
            from: 0; to: 100000
            enabled: demoCheck.checked
        }
    }
}
