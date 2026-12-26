import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services

/** The edge of every screen lights up twice. For ears that do not hear the sound. */
Variants {
    model: Notifs.flashing ? Quickshell.screens : []

    PanelWindow {
        required property var modelData

        screen: modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aether-corners"
        WlrLayershell.layer: WlrLayer.Overlay
        mask: Region {}
        anchors { left: true; right: true; top: true; bottom: true }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: 10
            border.color: Theme.primary
            opacity: 0

            SequentialAnimation on opacity {
                loops: 2
                NumberAnimation { to: 1; duration: 180 }
                NumberAnimation { to: 0; duration: 420 }
                onFinished: Notifs.flashing = false
            }
        }
    }
}
