import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

PanelWindow {
    id: win

    property string armed: ""   // action awaiting confirmation
    property int selected: -1   // chosen with the arrow keys

    visible: Visibilities.current === "session"
    color: "transparent"
    WlrLayershell.namespace: "aether-session"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onVisibleChanged: {
        selected = -1;
        armed = "";
    }
    onSelectedChanged: armed = ""

    HyprlandFocusGrab {
        windows: [win]
        active: win.visible
        onCleared: Visibilities.close("session")
    }

    readonly property list<var> actions: [
        { id: "lock", icon: "lock", label: "Lock", run: () => { Visibilities.close("session"); Visibilities.locked = true; } },
        { id: "logout", icon: "logout", label: "Log out", run: () => win.logOut() },
        { id: "suspend", icon: "dark_mode", label: "Suspend", run: () => { Visibilities.close("session"); Idle.sleep(); } },
        { id: "reboot", icon: "restart_alt", label: "Reboot", run: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        { id: "shutdown", icon: "power_settings_new", label: "Shut down", run: () => Quickshell.execDetached(["systemctl", "poweroff"]) }
    ]

    function logOut(): void {
        // "hyprctl dispatch exit" was the default before Hyprland 0.55. It no longer works.
        const own = Config.session.logoutCommand;
        if (own && own !== "hyprctl dispatch exit")
            Quickshell.execDetached(["sh", "-c", own]);
        else
            Hyprland.dispatch("hl.dsp.exit()");
    }

    function trigger(action): void {
        if (!action)
            return;
        // Destructive actions ask twice unless the user disabled confirmation
        const destructive = ["logout", "reboot", "shutdown"].includes(action.id);
        if (destructive && Config.session.confirmActions && armed !== action.id) {
            armed = action.id;
            return;
        }
        action.run();
    }

    // Dim the screen behind the menu
    Rectangle {
        anchors.fill: parent
        color: Theme.alpha("#000000", 0.5)

        MouseArea {
            anchors.fill: parent
            onClicked: Visibilities.close("session")
        }
    }

    RowLayout {
        anchors.centerIn: parent
        spacing: Appearance.padding.large

        focus: true
        Keys.onLeftPressed: win.selected = Math.max(0, win.selected - 1)
        Keys.onRightPressed: win.selected = Math.min(win.actions.length - 1, win.selected + 1)
        Keys.onTabPressed: win.selected = (win.selected + 1) % win.actions.length
        Keys.onReturnPressed: win.trigger(win.actions[win.selected])
        Keys.onEnterPressed: win.trigger(win.actions[win.selected])
        Keys.onEscapePressed: Visibilities.close("session")

        Repeater {
            model: win.actions

            StyledRect {
                id: tile

                required property var modelData
                required property int index
                readonly property bool isArmed: win.armed === modelData.id
                readonly property bool isSelected: win.selected === index

                implicitWidth: 120
                implicitHeight: 120
                radius: Appearance.rounding.large
                color: isArmed ? Theme.error : Theme.panel(Theme.surfaceContainerHigh)
                border.width: isSelected ? 2 : 1
                border.color: isArmed ? Theme.error : isSelected ? Theme.primary : Theme.outlineVariant

                StateLayer {
                    layerColor: tile.isArmed ? Theme.overError : Theme.overSurface
                    onClicked: win.trigger(tile.modelData)
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Appearance.padding.small

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: tile.modelData.icon
                        font.pixelSize: Appearance.font.huge
                        color: tile.isArmed ? Theme.overError : Theme.overSurface
                        fill: tile.isArmed ? 1 : 0
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: tile.isArmed ? "Sure?" : tile.modelData.label
                        color: tile.isArmed ? Theme.overError : Theme.overSurfaceVariant
                        font.pixelSize: Appearance.font.small
                    }
                }
            }
        }
    }
}
