import QtQuick
import qs.config
import qs.services
import qs.widgets

/** Your modes, and the two that Aether brings along. */
Flow {
    spacing: Appearance.padding.small

    Repeater {
        model: OwnModes.list

        TextButton {
            required property var modelData
            implicitHeight: 32
            kind: OwnModes.active === modelData.name ? "filled" : "tonal"
            icon: modelData.symbol || "tune"
            text: modelData.name || "No name"
            onClicked: OwnModes.toggle(modelData.name)
        }
    }
    TextButton {
        implicitHeight: 32
        kind: Modes.focus ? "filled" : "tonal"
        icon: "center_focus_strong"
        text: "Focus"
        onClicked: Modes.focus = !Modes.focus
    }
    TextButton {
        implicitHeight: 32
        kind: Modes.game ? "filled" : "tonal"
        icon: "sports_esports"
        text: "Game"
        onClicked: Modes.game = !Modes.game
    }
    TextButton {
        implicitHeight: 32
        kind: "plain"
        icon: OwnModes.list.length ? "edit" : "add"
        text: OwnModes.list.length ? "Change them…" : "Make your own…"
        onClicked: Visibilities.open("settings", "modes")
    }
}
