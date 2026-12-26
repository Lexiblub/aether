import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

PanelWindow {
    id: win

    readonly property string pos: Config.notifs.position
    readonly property bool below: pos.startsWith("bottom")

    screen: Windows.screen
    color: "transparent"
    WlrLayershell.namespace: "aether-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    // Only takes the keyboard when you click into the field for an answer
    WlrLayershell.keyboardFocus: Notifs.popups.some(n => n.hasInlineReply) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Normal
    anchors {
        top: !win.below
        bottom: win.below
        left: win.pos.endsWith("left")
        right: win.pos.endsWith("right")
    }
    margins {
        top: Appearance.padding.normal
        bottom: Appearance.padding.normal
        left: Appearance.padding.normal
        right: Appearance.padding.normal
    }
    implicitWidth: 380
    implicitHeight: Math.max(1, stack.implicitHeight)
    mask: Region {
        item: stack
    }

    ColumnLayout {
        id: stack
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Appearance.padding.normal

        Repeater {
            // Keeps the others and their timers when one comes or goes
            model: ScriptModel {
                values: win.below ? [...Notifs.popups].reverse() : Notifs.popups
            }

            NotificationCard {
                required property var modelData

                Layout.fillWidth: true
                notif: modelData
            }
        }
    }
}
