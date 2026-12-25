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

    onVisibleChanged: opened()
    Component.onCompleted: opened()

    function opened(): void {
        if (!visible)
            return;
        Session.look();
        // Asked for one of them, such as with "aether do shutdown": ready to confirm it
        selected = actions.findIndex(a => a.id === Visibilities.arg);
        armed = selected >= 0 ? Visibilities.arg : "";
    }

    function select(index: int): void {
        selected = index;
        armed = "";
    }

    HyprlandFocusGrab {
        windows: [win, ...ScreenKeyboard.windows]
        active: win.visible
        onCleared: Visibilities.close("session")
    }

    readonly property list<var> actions: [
        { id: "lock", icon: "lock", label: "Lock", run: () => { Visibilities.close("session"); Session.lock(); } },
        { id: "logout", icon: "logout", label: "Log out", run: () => Session.logOut() },
        { id: "suspend", icon: "dark_mode", label: "Sleep", run: () => { Visibilities.close("session"); Session.suspend(); } },
        ...(Session.canHibernate ? [{ id: "hibernate", icon: "mode_standby", label: "Hibernate", run: () => { Visibilities.close("session"); Session.hibernate(); } }] : []),
        { id: "reboot", icon: "restart_alt", label: "Restart", run: () => Session.reboot() },
        { id: "shutdown", icon: "power_settings_new", label: "Shut down", run: () => Session.powerOff() }
    ]

    // Less often: another system, the settings of the mainboard, a timer
    readonly property list<var> more: [
        ...Session.systems.map(e => ({ icon: "swap_horiz", label: `Restart into ${Session.systemName(e)}`, run: () => Session.rebootTo(e) })),
        ...(Session.canFirmware ? [{ icon: "developer_board", label: "Restart into the firmware settings", run: () => Session.firmware() }] : []),
        ...(Session.endsAt > Date.now()
            ? [{ icon: "timer_off", label: `Shuts down at ${Qt.formatTime(new Date(Session.endsAt), Config.bar.clock24h ? "hh:mm" : "h:mm ap")}. Click to keep it running`, run: () => Session.keepRunning() }]
            : [30, 60, 120].map(m => ({ icon: "timer", label: `Shut down in ${m === 30 ? "30 min" : m === 60 ? "1 hour" : "2 hours"}`, run: () => Session.powerOffIn(m) })))
    ]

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
        id: main
        anchors.centerIn: parent
        spacing: Appearance.padding.large

        focus: true
        Keys.onLeftPressed: win.select(Math.max(0, win.selected - 1))
        Keys.onRightPressed: win.select(Math.min(win.actions.length - 1, win.selected + 1))
        Keys.onTabPressed: win.select((win.selected + 1) % win.actions.length)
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
                        text: !tile.isArmed ? tile.modelData.label : "Sure?"
                        color: tile.isArmed ? Theme.overError : Theme.overSurfaceVariant
                        font.pixelSize: Appearance.font.small
                    }
                }
            }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: main.bottom
        anchors.topMargin: Appearance.padding.larger
        spacing: Appearance.padding.small

        Repeater {
            model: win.more

            TextButton {
                required property var modelData
                icon: modelData.icon
                text: modelData.label
                color: Theme.panel(Theme.surfaceContainerHigh)
                onClicked: modelData.run()
            }
        }
    }

    StyledRect {
        visible: Session.updating
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: main.top
        anchors.bottomMargin: Appearance.padding.larger
        width: warning.implicitWidth + Appearance.padding.larger * 2
        height: 44
        radius: Appearance.rounding.full
        color: Theme.error

        StyledText {
            id: warning
            anchors.centerIn: parent
            text: "Packages are being updated right now. Wait until that is done."
            color: Theme.overError
            font.weight: 600
        }
    }
}
