import Quickshell
import QtQuick
import qs.config
import qs.widgets
import "../../utils/When.js" as When

/** How many days until something that you look forward to: "14 July holidays". */
Column {
    id: root
    property var entry: ({})

    readonly property var what: entry.text ? When.parse(entry.text) : null
    readonly property int days: what ? Math.round((new Date(what.at).setHours(12, 0, 0, 0) - new Date(clock.date).setHours(12, 0, 0, 0)) / 864e5) : 0

    SystemClock {
        id: clock
        precision: SystemClock.Hours
    }

    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: !root.what ? "?" : root.days === 0 ? "Today" : `${Math.abs(root.days)}`
        font.pixelSize: root.what && root.days ? 64 : 40
        font.weight: 700
        color: Theme.primary
    }
    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: !root.what ? "Right-click, and say when" : [root.days === 0 ? "" : `${Math.abs(root.days) === 1 ? "day" : "days"} ${root.days > 0 ? "until" : "since"}`, root.what.label || Qt.formatDate(new Date(root.what.at), "d MMMM")].filter(t => t).join(" ")
    }
}
