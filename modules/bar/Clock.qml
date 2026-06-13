import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

ColumnLayout {
    id: root

    property bool vertical: true
    spacing: 0

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property string hh: Qt.formatDateTime(clock.date, Config.bar.clock24h ? "HH" : "hh")
    readonly property string mm: Qt.formatDateTime(clock.date, "mm")

    StyledText {
        Layout.alignment: Qt.AlignCenter
        text: root.vertical ? root.hh : `${root.hh}:${root.mm}`
        font.weight: 600
        color: Theme.primary
    }

    StyledText {
        visible: root.vertical
        Layout.alignment: Qt.AlignCenter
        text: root.mm
        font.weight: 600
    }
}
