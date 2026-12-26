import QtQuick
import QtQuick.Layouts
import qs.services

/** An option of Hyprland that is a number. */
RowLayout {
    id: root

    required property string path
    property string label: ""
    property alias from: slider.from
    property alias to: slider.to
    property alias stepSize: slider.stepSize
    property alias fmt: slider.fmt
    readonly property var value: HyprConf.current[path]

    Layout.fillWidth: true
    Component.onCompleted: HyprConf.read([path])

    OptionSlider {
        id: slider
        label: root.label
        // Gaps come as { top, right, bottom, left }, or as text
        value: typeof root.value === "object" ? root.value?.top ?? 0 : parseFloat(root.value) || 0
        fmt: v => `${Math.round(v)}`
        stepSize: 1
        onMoved: v => HyprConf.set(root.path, stepSize >= 1 ? Math.round(v) : Math.round(v * 1000) / 1000)
    }
    HyprReset {
        path: root.path
    }
}
