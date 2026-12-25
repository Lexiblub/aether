import QtQuick
import qs.config
import qs.services
import qs.widgets

/** For how long nobody should disturb you. */
Flow {
    spacing: Appearance.padding.small

    function morning(): int {
        const now = new Date();
        const then = new Date(now.getFullYear(), now.getMonth(), now.getDate() + (now.getHours() >= 5 ? 1 : 0), 7);
        return Math.round((then - now) / 60000);
    }

    Repeater {
        model: [{ text: "1 hour", minutes: () => 60 }, { text: "4 hours", minutes: () => 240 }, { text: "Until morning", minutes: () => morning() }]

        TextButton {
            required property var modelData
            implicitHeight: 32
            text: modelData.text
            onClicked: Notifs.quietFor(modelData.minutes())
        }
    }
    TextButton {
        implicitHeight: 32
        kind: "plain"
        icon: "schedule"
        text: "Quiet hours…"
        onClicked: Visibilities.open("settings", "notifications/Quiet hours")
    }
}
