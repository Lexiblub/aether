import QtQuick
import qs.config
import qs.services
import qs.widgets

/** How busy the processor is, and how full the memory. */
BarItem {
    id: root

    hint: `Processor ${Math.round(SystemStats.cpu * 100)}%\nMemory ${Math.round(SystemStats.mem * 100)}%` + (SystemStats.temp ? `\n${Math.round(SystemStats.temp)} °C` : "")

    Component.onCompleted: SystemStats.watchers++
    Component.onDestruction: SystemStats.watchers--

    component Level: Rectangle {
        property real value: 0
        width: 6
        height: 26
        radius: 3
        color: Theme.raised(Theme.surfaceContainerHighest)

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: Math.max(3, parent.height * parent.value)
            radius: 3
            color: parent.value > 0.9 ? Theme.error : parent.color2
        }
        property color color2: Theme.primary
    }

    Item {
        implicitWidth: levels.width + 12
        implicitHeight: levels.height + 6
        width: implicitWidth
        height: implicitHeight

        Row {
            id: levels
            anchors.centerIn: parent
            spacing: 5

            Level {
                value: SystemStats.cpu
            }
            Level {
                value: SystemStats.mem
                color2: Theme.tertiary
            }
        }

        StateLayer {
            radius: Appearance.rounding.small
            onClicked: Visibilities.toggle("tasks", "")
        }
    }
}
