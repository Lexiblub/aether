import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

/** The time. Once a minute is enough: hands that jump every second would cost battery all day. */
Item {
    id: root
    property var entry: ({})
    readonly property string look: entry.style ?? ""

    implicitWidth: body.item?.implicitWidth ?? 0
    implicitHeight: body.item?.implicitHeight ?? 0

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Loader {
        id: body
        sourceComponent: root.look === "analog" ? hands : root.look === "stacked" ? stacked : digits
    }

    Component {
        id: digits
        ColumnLayout {
            spacing: -4
            StyledText {
                text: Qt.formatTime(clock.date, Config.bar.clock24h ? "HH:mm" : "h:mm AP")
                font.pixelSize: 92
                font.weight: 700
                color: Theme.primary
            }
            StyledText {
                text: Qt.formatDate(clock.date, "dddd, d MMMM")
                font.pixelSize: 22
                font.weight: 500
                color: Theme.overSurface
            }
        }
    }
    Component {
        id: stacked
        ColumnLayout {
            spacing: -34
            StyledText {
                text: Qt.formatTime(clock.date, Config.bar.clock24h ? "HH" : "hh AP").slice(0, 2)
                font.pixelSize: 148
                font.weight: 800
                color: Theme.primary
            }
            StyledText {
                text: Qt.formatTime(clock.date, "mm")
                font.pixelSize: 148
                font.weight: 800
                color: Theme.overSurface
            }
            StyledText {
                Layout.topMargin: 34
                Layout.leftMargin: 6
                text: Qt.formatDate(clock.date, "ddd, d MMM")
                font.pixelSize: 22
                font.weight: 500
                color: Theme.overSurface
            }
        }
    }
    Component {
        id: hands
        Rectangle {
            id: face
            readonly property real minutes: clock.date.getHours() * 60 + clock.date.getMinutes()

            implicitWidth: 200
            implicitHeight: 200
            radius: 100
            color: root.entry.card ? "transparent" : Theme.panel(Theme.surface)

            Repeater {
                model: 12
                Item {
                    required property int index
                    anchors.fill: parent
                    rotation: index * 30
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 10
                        width: parent.index % 3 === 0 ? 5 : 3
                        height: parent.index % 3 === 0 ? 14 : 8
                        radius: width / 2
                        color: parent.index % 3 === 0 ? Theme.overSurface : Theme.outline
                    }
                }
            }
            component Hand: Item {
                property real angle: 0
                property real part: 0.5
                property real thick: 6
                property color shade: Theme.overSurface
                anchors.fill: parent
                rotation: angle
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height / 2 - height + 8
                    width: parent.thick
                    height: parent.height / 2 * parent.part + 8
                    radius: width / 2
                    color: parent.shade
                }
            }
            Hand {
                angle: face.minutes / 2
                part: 0.5
                thick: 9
            }
            Hand {
                angle: face.minutes % 60 * 6
                part: 0.76
                thick: 5
                shade: Theme.primary
            }
            Rectangle {
                anchors.centerIn: parent
                width: 14
                height: 14
                radius: 7
                color: Theme.primary
            }
        }
    }
}
