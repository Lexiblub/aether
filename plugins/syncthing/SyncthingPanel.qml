import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Panel {
    id: win
    required property var main

    name: "syncthing"
    implicitWidth: 460

    function folderState(f): string {
        if (f.paused)
            return "Paused";
        if (f.errors > 0 || f.state === "error")
            return f.errors ? `${f.errors} files do not work` : "Does not work";
        if (f.needBytes > 0)
            return `${Math.floor((f.globalBytes - f.needBytes) / f.globalBytes * 100)}%, ${SystemStats.fmtBytes(f.needBytes)} to go`;
        return f.state === "scanning" ? "Looking for changes" : "Up to date";
    }

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    text: "Syncthing"
                    font.pixelSize: Appearance.font.large
                    font.weight: 600
                }
                StyledText {
                    Layout.fillWidth: true
                    text: win.main.state
                    color: win.main.broken ? Theme.error : Theme.overSurfaceVariant
                    wrapMode: Text.Wrap
                    font.pixelSize: Appearance.font.small
                }
            }
            IconButton {
                visible: !win.main.problem
                icon: win.main.paused ? "play_arrow" : "pause"
                onClicked: win.main.run(win.main.paused ? "resume" : "pause")
                Hint { text: win.main.paused ? "Go on" : "Pause" }
            }
            IconButton {
                visible: !win.main.problem
                icon: "sync"
                onClicked: win.main.run("scan")
                Hint { text: "Look for changes now" }
            }
            IconButton {
                visible: !win.main.problem
                icon: "open_in_new"
                onClicked: win.main.page()
                Hint { text: "Open its page" }
            }
        }
        TextButton {
            visible: win.main.problem === "off"
            icon: "play_arrow"
            text: "Start it"
            onClicked: win.main.run("start")
        }
        TextButton {
            visible: win.main.empty && !win.main.problem
            icon: "open_in_new"
            text: "Add folders and devices"
            onClicked: win.main.page()
        }
        Repeater {
            model: win.main.problem ? 0 : win.main.folders.length
            Item {
                id: row
                required property int index
                readonly property var one: win.main.folders[index] ?? ({ name: "", path: "" })
                Layout.fillWidth: true
                implicitHeight: 48

                StateLayer {
                    radius: Appearance.rounding.small
                    onClicked: Apps.openWith(row.one.path)
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.small
                    anchors.rightMargin: Appearance.padding.small
                    spacing: Appearance.padding.normal
                    MaterialIcon {
                        text: row.one.errors > 0 ? "folder_off" : "folder"
                        color: row.one.errors > 0 ? Theme.error : Theme.primary
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        StyledText {
                            Layout.fillWidth: true
                            text: row.one.name
                            elide: Text.ElideRight
                        }
                        StyledText {
                            text: win.folderState(row.one)
                            color: Theme.overSurfaceVariant
                            font.pixelSize: Appearance.font.small
                        }
                    }
                }
                Rectangle {
                    // How far it is
                    anchors.bottom: parent.bottom
                    x: Appearance.padding.small
                    visible: row.one.needBytes > 0
                    width: (parent.width - 2 * x) * (row.one.globalBytes ? 1 - row.one.needBytes / row.one.globalBytes : 0)
                    height: 3
                    radius: 1.5
                    color: Theme.primary
                }
            }
        }
        Flow {
            Layout.fillWidth: true
            visible: !win.main.problem && win.main.devices.length > 0
            spacing: Appearance.padding.normal
            Repeater {
                model: win.main.problem ? [] : win.main.devices
                Row {
                    id: device
                    required property var modelData
                    spacing: 6
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: device.modelData.on ? Theme.primary : "transparent"
                        border.width: device.modelData.on ? 0 : 1.5
                        border.color: Theme.outline
                    }
                    StyledText {
                        text: device.modelData.name
                        color: device.modelData.on ? Theme.overSurface : Theme.overSurfaceVariant
                    }
                }
            }
        }
    }
}
