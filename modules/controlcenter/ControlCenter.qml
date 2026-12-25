import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Panel {
    id: win

    property string expanded: ""        // a list that is unfolded: "wifi", "bluetooth", "sound", "dnd"
    property bool editing: false

    name: "controlcenter"
    anchors.top: true
    anchors.bottom: true
    anchors.right: true
    margins.top: Appearance.padding.normal
    margins.bottom: Appearance.padding.normal
    margins.right: Appearance.padding.normal
    implicitWidth: 420
    implicitHeight: 600         // it reaches from the upper to the lower edge anyway

    onVisibleChanged: {
        if (visible)
            opened();
    }
    Component.onCompleted: {
        if (visible)
            opened();
    }

    function opened(): void {
        editing = false;
        expand(["wifi", "bluetooth", "sound", "dnd", "drives", "vpn", "hotspot", "phone", "battery", "modes"].includes(Visibilities.arg) ? Visibilities.arg : "");
        flick.contentY = 0;
        if (Visibilities.arg === "notifications")
            scrollSoon.restart();
    }

    Timer {
        // Once everything has its size
        id: scrollSoon
        interval: 60
        onTriggered: flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, cards.placeOf("notifications")))
    }

    function expand(which: string): void {
        expanded = which;
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true

        ColumnLayout {
            id: col
            width: parent.width
            spacing: Appearance.padding.normal

            RowLayout {
                Layout.fillWidth: true
                spacing: 0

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
                    TapHandler {
                        onTapped: Visibilities.open("dashboard", "")
                    }
                }

                Item { Layout.fillWidth: true }

                IconButton {
                    icon: win.editing ? "check" : "edit"
                    active: win.editing
                    onClicked: {
                        win.editing = !win.editing;
                        win.expanded = "";
                    }
                    Hint {
                        text: "Choose what is here"
                    }
                }
                IconButton {
                    icon: "settings"
                    onClicked: Visibilities.open("settings", "")
                }
                IconButton {
                    icon: "lock"
                    onClicked: Visibilities.locked = true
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
                editing: win.editing
                onToggleExpand: which => win.expand(win.expanded === which ? "" : which)
            }

            // The list that belongs to a tile
            Loader {
                Layout.fillWidth: true
                visible: active
                active: win.expanded !== "" && win.expanded !== "battery"      // that one is below its card
                sourceComponent: ({ wifi: wifiList, bluetooth: bluetoothList, sound: soundList, dnd: dndList, drives: driveList, vpn: vpnList, hotspot: hotspotCard, phone: phoneList, modes: modeList })[win.expanded] ?? null

                Component { id: wifiList; WifiList {} }
                Component { id: bluetoothList; BluetoothList {} }
                Component { id: soundList; SoundList {} }
                Component { id: dndList; DndList {} }
                Component { id: driveList; DriveList {} }
                Component { id: vpnList; VpnList {} }
                Component { id: hotspotCard; HotspotCard {} }
                Component { id: phoneList; PhoneList {} }
                Component { id: modeList; ModeList {} }
            }

            Cards {
                id: cards
                Layout.fillWidth: true
                editing: win.editing
                expanded: win.expanded
                onExpand: which => win.expand(win.expanded === which ? "" : which)
            }
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
