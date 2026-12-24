import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win

        required property var modelData
        readonly property string pos: Config.bar.position
        readonly property bool vertical: pos === "left" || pos === "right"
        readonly property int gap: Config.bar.floating ? Appearance.padding.normal : 0

        screen: modelData
        color: "transparent"
        WlrLayershell.namespace: "aether-bar"
        anchors {
            left: vertical ? pos === "left" : true
            right: vertical ? pos === "right" : true
            top: vertical ? true : pos === "top"
            bottom: vertical ? true : pos === "bottom"
        }
        margins {
            left: gap
            right: gap
            top: gap
            bottom: gap
        }
        implicitWidth: vertical ? Config.bar.size : 0
        implicitHeight: vertical ? 0 : Config.bar.size

        IdleInhibitor {
            window: win
            enabled: Idle.keepAwake
        }

        StyledRect {
            anchors.fill: parent
            color: Theme.panel(Theme.surface)
            radius: Config.bar.floating ? Appearance.rounding.large : 0

            GridLayout {
                anchors.fill: parent
                anchors.margins: Appearance.padding.small
                columns: win.vertical ? 1 : -1
                rows: win.vertical ? -1 : 1
                columnSpacing: Appearance.padding.small
                rowSpacing: Appearance.padding.small

                IconButton {
                    Layout.alignment: Qt.AlignCenter
                    icon: "asterisk"
                    iconColor: Theme.primary
                    onClicked: Visibilities.toggle("launcher", "")
                }

                Workspaces {
                    visible: Config.bar.showWorkspaces
                    vertical: win.vertical
                    Layout.alignment: Qt.AlignCenter
                }

                Item { Layout.fillWidth: !win.vertical; Layout.fillHeight: win.vertical }

                ActiveWindow {
                    visible: Config.bar.showActiveWindow && !!toplevel
                    vertical: win.vertical
                    Layout.alignment: Qt.AlignCenter
                    Layout.maximumWidth: win.vertical ? win.width : 320
                }

                Item { Layout.fillWidth: !win.vertical; Layout.fillHeight: win.vertical }

                MediaButton {
                    visible: Config.bar.showMedia && Players.list.length > 0
                    Layout.alignment: Qt.AlignCenter
                }

                Tray {
                    visible: Config.bar.showTray
                    vertical: win.vertical
                    Layout.alignment: Qt.AlignCenter
                }

                StatusIcons {
                    visible: Config.bar.showStatusIcons
                    vertical: win.vertical
                    Layout.alignment: Qt.AlignCenter
                }

                Clock {
                    visible: Config.bar.showClock
                    vertical: win.vertical
                    Layout.alignment: Qt.AlignCenter
                }

                IconButton {
                    Layout.alignment: Qt.AlignCenter
                    icon: "power_settings_new"
                    iconColor: Theme.error
                    onClicked: Visibilities.toggle("session", "")
                }
            }
        }
    }
}
