import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

BarItem {
    id: root

    readonly property string hh: Qt.formatDateTime(clock.date, Config.bar.clock24h ? "HH" : "hh AP").slice(0, 2)
    readonly property string mm: Qt.formatDateTime(clock.date, "mm")

    hint: Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy")

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Item {
        width: box.implicitWidth + 8
        height: box.implicitHeight + 6

        ColumnLayout {
            id: box
            anchors.centerIn: parent
            spacing: 0

            StyledText {
                Layout.alignment: Qt.AlignCenter
                text: root.vertical ? root.hh : `${root.hh}:${root.mm}${Config.bar.clock24h ? "" : Qt.formatDateTime(clock.date, " AP")}`
                font.weight: 600
                color: Theme.primary
            }
            StyledText {
                visible: root.vertical
                Layout.alignment: Qt.AlignCenter
                text: root.mm
                font.weight: 600
            }
            StyledText {
                visible: Config.bar.showDate
                Layout.alignment: Qt.AlignCenter
                text: Qt.formatDateTime(clock.date, root.vertical ? "ddd\nd" : "ddd d MMM")
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }

        StateLayer {
            radius: Appearance.rounding.small
            buttons: Qt.LeftButton | Qt.RightButton
            onClicked: root.openPanel("dashboard", "")
            onRightClicked: root.openPanel("dashboard", "timers")
        }
    }
}
