import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services

/** Pushing the pointer into a corner of the screen does what you chose for it. */
Variants {
    model: {
        const list = [];
        for (const screen of Quickshell.screens)
            for (const corner of ["topLeft", "topRight", "bottomLeft", "bottomRight"])
                if (Config.corners[corner])
                    list.push({ screen, corner });
        return list;
    }

    PanelWindow {
        id: win

        required property var modelData
        readonly property string corner: modelData.corner

        screen: modelData.screen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aether-edge"
        WlrLayershell.layer: WlrLayer.Overlay
        implicitWidth: 2
        implicitHeight: 2
        anchors {
            top: corner.startsWith("top")
            bottom: corner.startsWith("bottom")
            left: corner.endsWith("Left")
            right: corner.endsWith("Right")
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: {
                // Not in the middle of a game or a film
                if (!Hyprland.monitorFor(win.screen)?.activeWorkspace?.hasFullscreen)
                    Actions.run(Config.corners[win.corner], "");
            }
        }
    }
}
