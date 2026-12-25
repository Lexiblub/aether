import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../../utils/When.js" as When

Panel {
    id: win
    required property var main

    name: "prayer"
    implicitWidth: 340

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.small

        StyledText {
            text: win.main.next ? `${win.main.next.name} in ${When.duration(Math.ceil((win.main.next.at - Date.now()) / 60000) * 60000)}` : "Prayer times"
            font.pixelSize: Appearance.font.large
            font.weight: 600
        }
        StyledText {
            Layout.bottomMargin: Appearance.padding.small
            text: `${win.main.hijri.day} ${win.main.hijri.name} ${win.main.hijri.year}`
            color: Theme.overSurfaceVariant
        }
        Repeater {
            model: win.main.today
            StyledRect {
                id: row
                required property var modelData
                readonly property bool next: win.main.next?.at === modelData.at
                readonly property bool gone: modelData.at < win.main.now

                Layout.fillWidth: true
                implicitHeight: 38
                radius: Appearance.rounding.small
                color: next ? Theme.primaryContainer : "transparent"
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.rightMargin: Appearance.padding.normal
                    StyledText {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        font.weight: row.next ? 600 : 400
                        color: row.next ? Theme.overPrimaryContainer : row.gone ? Theme.outline : Theme.overSurface
                    }
                    StyledText {
                        text: win.main.clock(row.modelData.at)
                        font.weight: row.next ? 600 : 400
                        color: row.next ? Theme.overPrimaryContainer : row.gone ? Theme.outline : Theme.overSurface
                    }
                }
            }
        }
        RowLayout {
            Layout.topMargin: Appearance.padding.small
            visible: win.main.place !== null
            spacing: Appearance.padding.normal
            MaterialIcon {
                text: "navigation"
                rotation: win.main.qibla
                color: Theme.primary
            }
            StyledText {
                Layout.fillWidth: true
                text: `Qibla: ${Math.round(win.main.qibla)}° from north`
                color: Theme.overSurfaceVariant
                font.pixelSize: Appearance.font.small
            }
            IconButton {
                visible: win.main.calling
                icon: "volume_off"
                onClicked: win.main.quiet()
                Hint { text: "Quiet" }
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: win.main.place !== null && !win.main.today.length
            wrapMode: Text.Wrap
            text: "The sun does not rise or does not set there today, so there are no times to calculate."
            color: Theme.overSurfaceVariant
        }
        TextButton {
            visible: win.main.place === null
            icon: "location_on"
            text: "Choose your place"
            onClicked: Plugins.settings("prayer")
        }
    }
}
