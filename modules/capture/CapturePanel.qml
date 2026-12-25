import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

PanelWindow {
    id: win

    visible: Visibilities.current === "capture"
    color: "transparent"
    WlrLayershell.namespace: "aether-capture"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: Math.round(screen.height * 0.12)
    implicitWidth: row.implicitWidth + Appearance.padding.large * 2
    implicitHeight: 110

    HyprlandFocusGrab {
        windows: [win]
        active: win.visible
        onCleared: Visibilities.close("capture")
    }

    Shortcut {
        sequence: "Escape"
        onActivated: Visibilities.close("capture")
    }

    function run(args): void {
        Visibilities.close("capture");
        // Tiny delay so the panel is gone before slurp/grim grab the screen
        runTimer.args = args;
        runTimer.restart();
    }

    Timer {
        id: runTimer
        property var args: []
        interval: 200
        onTriggered: Quickshell.execDetached(args)
    }

    readonly property list<var> tools: [
        { icon: "screenshot_region", label: "Region", args: [`${Paths.scripts}/screenshot.sh`, "region"] },
        { icon: "select_window", label: "Window", args: [`${Paths.scripts}/screenshot.sh`, "window"] },
        { icon: "fullscreen", label: "Screen", args: [`${Paths.scripts}/screenshot.sh`, "screen"] },
        { icon: "screen_record", label: "Record", args: [`${Paths.scripts}/record.sh`, "toggle"] },
        { icon: "crop", label: "Rec. region", args: [`${Paths.scripts}/record.sh`, "start", "region"] },
        { icon: "colorize", label: "Pick color", args: [`${Paths.scripts}/colorpick.sh`] }
    ]

    StyledRect {
        anchors.fill: parent
        color: Theme.panel(Theme.surfaceContainer)
        radius: Appearance.rounding.large
        border.width: 1
        border.color: Theme.outlineVariant

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: Appearance.padding.normal

            Repeater {
                model: win.tools

                StyledRect {
                    id: tool

                    required property var modelData

                    implicitWidth: 80
                    implicitHeight: 80
                    radius: Appearance.rounding.normal
                    color: "transparent"

                    StateLayer {
                        onClicked: win.run(tool.modelData.args)
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Appearance.padding.small

                        MaterialIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: tool.modelData.icon
                            font.pixelSize: Appearance.font.huge
                            color: Theme.primary
                        }
                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: tool.modelData.label
                            font.pixelSize: Appearance.font.small
                            color: Theme.overSurfaceVariant
                        }
                    }
                }
            }
        }
    }
}
