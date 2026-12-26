import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

Panel {
    id: win
    required property var main

    name: "hyprpm"
    implicitWidth: 500
    Component.onCompleted: main.look()

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        StyledText {
            Layout.fillWidth: true
            text: "Plugins of Hyprland"
            font.pixelSize: Appearance.font.large
            font.weight: 600
        }
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: win.main.missing ? "The program hyprpm is missing. It does the work, and Arch has it as a package of its own."
                : "They become a part of Hyprland, so a bad one can end your session. After each update of Hyprland they have to be built again."
            color: Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
        ListView {
            id: view
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 400)
            clip: true
            model: Rows {
                of: win.main.list
            }
            delegate: RowLayout {
                id: row
                required property int index
                readonly property var one: win.main.list[index] ?? ({ name: "", from: "", on: false })
                width: view.width
                height: 48
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        Layout.fillWidth: true
                        text: row.one.name
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: row.one.broken ? "Could not be built" : row.one.from
                        color: row.one.broken ? Theme.error : Theme.overSurfaceVariant
                        font.pixelSize: Appearance.font.small
                    }
                }
                IconButton {
                    // hyprpm only knows how to remove all that came from one address
                    visible: win.main.list.findIndex(p => p.from === row.one.from) === row.index
                    icon: "delete"
                    onClicked: win.main.run("remove", row.one.from)
                    Hint { text: `Remove ${row.one.from}, with all its plugins` }
                }
                StyledSwitch {
                    on: row.one.on
                    enabled: !row.one.broken
                    onClicked: win.main.run(row.one.on ? "disable" : "enable", row.one.name)
                }
            }
        }
        StyledText {
            visible: win.main.known && !win.main.missing && win.main.list.length === 0
            text: "There are none yet"
            color: Theme.overSurfaceVariant
        }
        StyledTextField {
            id: address
            Layout.fillWidth: true
            visible: !win.main.missing
            placeholderText: "Add: https://github.com/hyprwm/hyprland-plugins"
            onAccepted: {
                if (/^https:\/\/\S+$/.test(text.trim()))
                    win.main.run("add", text.trim());
            }
        }
        TextButton {
            visible: win.main.list.length > 0
            icon: "update"
            text: "Update and build them again"
            onClicked: win.main.run("update")
        }
    }
}
