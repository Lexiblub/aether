import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

PanelWindow {
    id: win

    visible: Notifs.popups.length > 0
    color: "transparent"
    WlrLayershell.namespace: "aether-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    anchors.right: true
    margins.top: Appearance.padding.large
    margins.right: Appearance.padding.large
    implicitWidth: 380
    implicitHeight: stack.implicitHeight

    ColumnLayout {
        id: stack
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Appearance.padding.normal

        Repeater {
            // Keeps the others and their timers when one comes or goes
            model: ScriptModel {
                values: Notifs.popups
            }

            NotificationCard {
                required property var modelData

                Layout.fillWidth: true
                notif: modelData
                isPopup: true
            }
        }
    }
}
