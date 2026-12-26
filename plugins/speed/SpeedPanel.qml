import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../../utils/When.js" as When

Panel {
    id: win
    required property var main

    name: "speed"
    implicitWidth: 440

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.large

        RowLayout {
            Layout.fillWidth: true
            Repeater {
                model: [{ id: "down", name: "Download", icon: "download" }, { id: "up", name: "Upload", icon: "upload" }, { id: "delay", name: "Delay", icon: "timer" }]
                Item {
                    id: part
                    required property var modelData
                    readonly property real value: win.main.now[modelData.id] ?? (win.main.part || win.main.failed ? 0 : win.main.past[0]?.[modelData.id] ?? 0)
                    readonly property bool busy: win.main.part === modelData.id
                    Layout.fillWidth: true
                    implicitHeight: numbers.height

                    Column {
                        id: numbers
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 2
                        MaterialIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: part.modelData.icon
                            color: part.busy ? Theme.primary : Theme.overSurfaceVariant
                        }
                        StyledText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: part.busy ? "…" : !part.value ? "–" : part.modelData.id === "delay" ? `${Math.round(part.value)} ms` : win.main.rate(part.value)
                            font.pixelSize: Appearance.font.large
                            font.weight: 600
                        }
                        StyledText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: part.modelData.name
                            color: Theme.overSurfaceVariant
                            font.pixelSize: Appearance.font.small
                        }
                    }
                }
            }
        }
        TextButton {
            Layout.alignment: Qt.AlignHCenter
            kind: "filled"
            enabled: win.main.part === "" && Network.connected
            icon: "speed"
            text: win.main.part ? "Measuring…" : "Measure now"
            onClicked: win.main.start()
        }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: win.main.failed ? "speed.cloudflare.com does not answer" : "Takes up to 20 seconds, and up to half a gigabyte with a fast line"
            color: win.main.failed ? Theme.error : Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
        ColumnLayout {
            Layout.fillWidth: true
            visible: win.main.past.length > 0
            spacing: Appearance.padding.small
            Repeater {
                model: win.main.past.slice(0, 6)
                RowLayout {
                    id: old
                    required property var modelData
                    Layout.fillWidth: true
                    StyledText {
                        Layout.fillWidth: true
                        text: `${When.ago(old.modelData.at)}  ·  ${old.modelData.network}`
                        elide: Text.ElideRight
                        color: Theme.overSurfaceVariant
                    }
                    StyledText {
                        text: `${win.main.rate(old.modelData.down)}  /  ${win.main.rate(old.modelData.up)}`
                    }
                }
            }
        }
    }
}
