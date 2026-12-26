import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services
import qs.widgets

/** Draw on the screen itself, to show something to others. */
PanelWindow {
    id: win

    screen: Windows.screen
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aether-draw"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Drawing {
        id: drawing
        anchors.fill: parent
        tool: "pen"
        onWritten: keys.forceActiveFocus()
    }

    StyledRect {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        width: row.width + Appearance.padding.normal * 2
        height: row.height + Appearance.padding.small * 2
        radius: Appearance.rounding.large
        color: Theme.surface
        border.width: 1
        border.color: Theme.outlineVariant

        MouseArea {
            anchors.fill: parent
        }

        Row {
            id: row
            anchors.centerIn: parent

            DrawingTools {
                id: tools
                width: Math.min(win.width - 260, 860)
                drawing: drawing
                onScreen: true
            }
            IconButton {
                icon: "delete_sweep"
                iconSize: Appearance.font.large
                onClicked: drawing.clear()
                Hint {
                    text: "Wipe everything away"
                }
            }
            IconButton {
                icon: "photo_camera"
                iconSize: Appearance.font.large
                onClicked: Capture.screen()
                Hint {
                    text: "Take a picture of it"
                }
            }
            IconButton {
                icon: "close"
                iconSize: Appearance.font.large
                onClicked: Capture.drawing = false
            }
        }
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape)
                Capture.drawing = false;
            else if (!tools.keyPressed(event))
                return;
            event.accepted = true;
        }
    }
}
