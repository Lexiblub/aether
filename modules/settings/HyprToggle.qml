import QtQuick
import QtQuick.Layouts
import qs.services

/** An option of Hyprland that is on or off. */
RowLayout {
    id: root

    required property string path       // "input.touchpad.tap_to_click"
    property string label: ""
    property string desc: ""
    property var on: true               // the values it has then
    property var off: false
    readonly property var value: HyprConf.current[path]

    Layout.fillWidth: true
    Component.onCompleted: HyprConf.read([path])

    OptionToggle {
        label: root.label
        desc: root.desc
        // Hyprland answers 1 for some that are true
        checked: root.on === true ? !!root.value : root.value === root.on
        onToggled: v => HyprConf.set(root.path, v ? root.on : root.off)
    }
    HyprReset {
        path: root.path
    }
}
