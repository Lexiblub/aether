import QtQuick
import qs.config
import qs.services
import qs.widgets

/** Tells you while something listens, watches, or sees your screen. */
BarItem {
    id: root

    readonly property var signs: [
        { on: Privacy.mic, icon: "mic", text: `Microphone: ${Privacy.micApps.join(", ")}`, color: Theme.tertiary },
        { on: Privacy.camera, icon: "videocam", text: `Camera: ${Privacy.cameraApps.join(", ")}`, color: Theme.secondary },
        { on: Privacy.screen, icon: "screen_share", text: "Something sees your screen", color: Theme.error }
    ].filter(s => s.on)

    shown: signs.length > 0
    hint: signs.map(s => s.text).join("\n")

    Grid {
        columns: root.vertical ? 1 : 3
        spacing: 3

        Repeater {
            model: root.signs

            StyledRect {
                required property var modelData
                width: 24
                height: 24
                radius: 12
                color: Theme.alpha(modelData.color, 0.25)

                MaterialIcon {
                    anchors.centerIn: parent
                    text: parent.modelData.icon
                    font.pixelSize: Appearance.font.normal
                    fill: 1
                    color: parent.modelData.color
                }
            }
        }
    }

    TapHandler {
        onTapped: root.openPanel("controlcenter", "sound")
    }
}
