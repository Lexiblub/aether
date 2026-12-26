import Quickshell
import QtQuick
import qs.modules.dashboard

Item {
    property var entry: ({})
    implicitWidth: 300
    implicitHeight: month.implicitHeight

    SystemClock {
        id: clock
        precision: SystemClock.Hours
    }
    MonthView {
        id: month
        width: parent.width
        today: clock.date
    }
}
