import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

Panel {
    id: win
    required property var main

    name: "calm"
    implicitWidth: 520

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: "Calm sounds"
                font.pixelSize: Appearance.font.large
                font.weight: 600
            }
            IconButton {
                icon: win.main.playing ? "stop" : "play_arrow"
                active: win.main.playing
                onClicked: win.main.toggle()
                Hint { text: win.main.playing ? "Stop" : "Play" }
            }
        }
        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: Appearance.padding.small
            rowSpacing: Appearance.padding.small
            uniformCellWidths: true

            Repeater {
                model: win.main.sounds
                StyledRect {
                    id: cell
                    required property var modelData
                    readonly property real level: win.main.mix[modelData.id] ?? 0

                    Layout.fillWidth: true
                    implicitHeight: 84
                    radius: Appearance.rounding.normal
                    color: level && win.main.playing ? Theme.primaryContainer : Theme.raised(level ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)

                    StateLayer {
                        radius: cell.radius
                        buttons: Qt.LeftButton | Qt.RightButton
                        // While nothing plays, a click on one that is in the mix plays it
                        onClicked: win.main.set(cell.modelData.id, cell.level && win.main.playing ? 0 : cell.level || 0.6)
                        onRightClicked: if (cell.modelData.own)
                            win.main.remove(cell.modelData)
                    }
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Appearance.padding.normal
                        spacing: 2
                        MaterialIcon {
                            text: cell.modelData.icon
                            fill: cell.level ? 1 : 0
                            color: cell.level ? Theme.primary : Theme.overSurfaceVariant
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: cell.modelData.name
                            elide: Text.ElideRight
                        }
                        StyledSlider {
                            Layout.fillWidth: true
                            implicitHeight: 14
                            opacity: cell.level ? 1 : 0
                            enabled: cell.level > 0
                            value: cell.level
                            from: 0.05
                            onMoved: win.main.set(cell.modelData.id, value)
                        }
                    }
                }
            }
            StyledRect {
                id: adder
                Layout.fillWidth: true
                implicitHeight: 84
                radius: Appearance.rounding.normal
                color: Theme.raised(Theme.surfaceContainerHigh)
                StateLayer {
                    radius: adder.radius
                    onClicked: win.main.add()
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Appearance.padding.normal
                    MaterialIcon {
                        text: "add"
                        color: Theme.overSurfaceVariant
                    }
                    StyledText {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        text: "Your own file"
                    }
                }
            }
        }
        StyledSlider {
            Layout.fillWidth: true
            icon: "volume_up"
            value: win.main.volume
            from: 0.05
            onMoved: win.main.setVolume(value)
        }
        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small
            Repeater {
                model: [0, 15, 30, 60, 120]
                TextButton {
                    required property int modelData
                    readonly property bool now: modelData ? Math.ceil((win.main.endsAt - Date.now()) / 60000) === modelData : !win.main.endsAt
                    kind: now ? "filled" : "tonal"
                    text: modelData ? modelData < 60 ? `Stop in ${modelData} min` : `${modelData / 60} h` : "Until I stop it"
                    onClicked: win.main.stopIn(modelData)
                }
            }
        }
        StyledText {
            visible: win.main.endsAt > 0
            text: `Fades out at ${Qt.formatTime(new Date(win.main.endsAt), "HH:mm")}`
            color: Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
    }
}
