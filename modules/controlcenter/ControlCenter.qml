import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

PanelWindow {
    id: win

    property string expanded: ""   // "" | "wifi" | "bluetooth"

    visible: Visibilities.current === "controlcenter"
    color: "transparent"
    WlrLayershell.namespace: "aether-controlcenter"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Normal
    anchors.top: true
    anchors.bottom: true
    anchors.right: true
    margins.top: Appearance.padding.normal
    margins.bottom: Appearance.padding.normal
    margins.right: Appearance.padding.normal
    implicitWidth: 420

    onVisibleChanged: {
        if (visible)
            opened();
    }
    Component.onCompleted: {
        if (visible)
            opened();
    }

    function opened(): void {
        expanded = "";
        Network.refresh();
    }

    HyprlandFocusGrab {
        windows: [win]
        active: win.visible
        onCleared: Visibilities.close("controlcenter")
    }

    Shortcut {
        sequence: "Escape"
        onActivated: Visibilities.close("controlcenter")
    }

    StyledRect {
        anchors.fill: parent
        color: Theme.panel(Theme.surface)
        radius: Appearance.rounding.large
        border.width: 1
        border.color: Theme.outlineVariant

        Flickable {
            anchors.fill: parent
            anchors.margins: Appearance.padding.large
            contentHeight: col.implicitHeight
            clip: true

            ColumnLayout {
                id: col
                width: parent.width
                spacing: Appearance.padding.normal

                // ----- header -----
                RowLayout {
                    Layout.fillWidth: true

                    ColumnLayout {
                        spacing: 0
                        StyledText {
                            text: Qt.formatDateTime(clock.date, "dddd")
                            font.pixelSize: Appearance.font.large
                            font.weight: 600
                            color: Theme.primary
                        }
                        StyledText {
                            text: Qt.formatDateTime(clock.date, "d MMMM yyyy")
                            font.pixelSize: Appearance.font.small
                            color: Theme.overSurfaceVariant
                        }
                    }

                    Item { Layout.fillWidth: true }

                    IconButton {
                        icon: "settings"
                        onClicked: {
                            Visibilities.close("controlcenter");
                            Visibilities.open("settings", "");
                        }
                    }
                    IconButton {
                        icon: "lock"
                        onClicked: {
                            Visibilities.close("controlcenter");
                            Visibilities.locked = true;
                        }
                    }
                    IconButton {
                        icon: "power_settings_new"
                        iconColor: Theme.error
                        onClicked: Visibilities.open("session", "")
                    }
                }

                Toggles {
                    Layout.fillWidth: true
                    expanded: win.expanded
                    onToggleExpand: which => win.expanded = win.expanded === which ? "" : which
                }

                WifiList {
                    Layout.fillWidth: true
                    visible: win.expanded === "wifi"
                }

                BluetoothList {
                    Layout.fillWidth: true
                    visible: win.expanded === "bluetooth"
                }

                // ----- sliders -----
                StyledSlider {
                    Layout.fillWidth: true
                    icon: Icons.volume(Audio.volume, Audio.muted)
                    value: Audio.volume
                    onMoved: Audio.setVolume(value)
                }

                StyledSlider {
                    Layout.fillWidth: true
                    visible: Brightness.available
                    icon: "brightness_6"
                    value: Brightness.value
                    onMoved: Brightness.set(value)
                }

                StyledSlider {
                    Layout.fillWidth: true
                    visible: KeyboardLight.available
                    icon: "backlight_high"
                    value: KeyboardLight.value
                    stepSize: KeyboardLight.stepSize
                    snapMode: Slider.SnapAlways
                    onMoved: KeyboardLight.set(value)
                }

                BatteryCard {
                    Layout.fillWidth: true
                    visible: Battery.present
                }

                PowerProfileRow {
                    Layout.fillWidth: true
                    visible: Power.available
                }

                MediaCard {
                    Layout.fillWidth: true
                    visible: Players.list.length > 0
                }

                WeatherCard {
                    Layout.fillWidth: true
                    visible: Weather.ready
                }

                StatsRow {
                    Layout.fillWidth: true
                }

                // ----- notifications -----
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Appearance.padding.normal

                    StyledText {
                        text: `Notifications (${Notifs.count})`
                        font.weight: 600
                    }
                    Item { Layout.fillWidth: true }
                    IconButton {
                        icon: "clear_all"
                        iconSize: Appearance.font.large
                        onClicked: Notifs.clearAll()
                    }
                }

                Repeater {
                    model: ScriptModel {
                        values: [...Notifs.all.values].reverse()
                    }

                    NotifRow {
                        required property var modelData
                        Layout.fillWidth: true
                        notif: modelData
                    }
                }

                StyledText {
                    visible: Notifs.count === 0
                    Layout.alignment: Qt.AlignHCenter
                    text: "All caught up"
                    color: Theme.overSurfaceVariant
                }
            }
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
