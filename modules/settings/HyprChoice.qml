import QtQuick
import QtQuick.Layouts
import qs.services

/** An option of Hyprland with a few values to choose from. */
RowLayout {
    id: root

    required property string path
    property string label: ""
    property string desc: ""
    property var values: []             // as Hyprland knows them
    property var names: []              // as people do
    readonly property var value: HyprConf.current[path]

    Layout.fillWidth: true
    Component.onCompleted: HyprConf.read([path])

    OptionChoice {
        label: root.label
        desc: root.desc
        options: root.names
        current: root.names[root.values.findIndex(v => `${v}` === `${root.value}` || v === false && !root.value || v === true && root.value === 1)] ?? ""
        onSelected: name => HyprConf.set(root.path, root.values[root.names.indexOf(name)])
    }
    HyprReset {
        path: root.path
        Layout.alignment: Qt.AlignTop
    }
}
