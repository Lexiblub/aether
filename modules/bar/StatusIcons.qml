import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

/** Network, Bluetooth, sound and battery. Each one opens its part of the control center. */
BarItem {
    id: root

    component Sign: BarItem {
        id: sign

        property alias icon: symbol.text
        property alias text: label.text
        property color color: Theme.overSurfaceVariant
        property string opens: ""

        signal middleClicked()

        vertical: root.vertical
        visible: shown
        Layout.alignment: Qt.AlignCenter
        implicitWidth: body.implicitWidth
        implicitHeight: body.implicitHeight

        GridLayout {
            id: body
            columns: root.vertical ? 1 : -1
            rows: root.vertical ? -1 : 1
            columnSpacing: 2
            rowSpacing: 0

            MaterialIcon {
                id: symbol
                Layout.alignment: Qt.AlignCenter
                color: sign.color
                font.pixelSize: Appearance.font.large
            }
            StyledText {
                id: label
                Layout.alignment: Qt.AlignCenter
                visible: text !== ""
                font.pixelSize: Appearance.font.small
                font.weight: 600
                color: sign.color
            }
        }

        MouseArea {
            width: sign.implicitWidth
            height: sign.implicitHeight
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: event => event.button === Qt.MiddleButton ? sign.middleClicked() : root.openPanel("controlcenter", sign.opens)
        }
    }

    StyledRect {
        width: grid.implicitWidth + Appearance.padding.small * 2
        height: grid.implicitHeight + Appearance.padding.small * 2
        radius: Appearance.rounding.full
        color: Theme.alpha(Theme.surfaceContainerHigh, 0.6)

        MouseArea {
            // Between the icons
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.openPanel("controlcenter", "")
        }

        GridLayout {
            id: grid
            anchors.centerIn: parent
            columns: root.vertical ? 1 : -1
            rows: root.vertical ? -1 : 1
            columnSpacing: Appearance.padding.small
            rowSpacing: Appearance.padding.small

            Sign {
                icon: Network.airplane ? "travel" : Network.ethernet ? "lan" : Network.other ? "cell_tower" : Icons.wifi(Network.strength, Network.connected)
                color: Network.connected && !Network.portal || Network.airplane ? Theme.overSurfaceVariant : Theme.error
                hint: Network.airplane ? "Airplane mode" : (Network.ssid || (Network.ethernet ? "Ethernet" : Network.other ? "Connected" : "Not connected")) + (Network.portal ? "\nwants you to log in" : "")
                opens: "wifi"
            }
            Sign {
                shown: BluetoothSvc.powered
                icon: BluetoothSvc.connectedCount > 0 ? "bluetooth_connected" : "bluetooth"
                hint: BluetoothSvc.devices.filter(d => d.connected).map(d => d.name).join("\n") || "Bluetooth"
                opens: "bluetooth"
            }
            Sign {
                icon: Icons.volume(Audio.volume, Audio.muted)
                color: Audio.muted ? Theme.error : Theme.overSurfaceVariant
                hint: `${Math.round(Audio.volume * 100)}%  ·  ${Audio.nameOf(Audio.sink)}`
                opens: "sound"
                onScrolled: by => by > 0 ? Audio.increment() : Audio.decrement()
                onMiddleClicked: Audio.toggleMute()
            }
            Sign {
                shown: Audio.micMuted
                icon: "mic_off"
                color: Theme.error
                hint: "Microphone off"
                opens: "sound"
                onMiddleClicked: Audio.toggleMicMute()
            }
            Sign {
                shown: Idle.keepAwake
                icon: "coffee"
                hint: "The screen stays on"
            }
            Sign {
                shown: Config.bar.showBattery && Battery.present
                icon: Icons.battery(Battery.percentage, Battery.charging)
                // The bar is narrow: no room for a % sign below the icon
                text: root.vertical ? `${Battery.percent}` : `${Battery.percent}%`
                color: Battery.low ? Theme.error : Battery.charging ? Theme.primary : Theme.overSurfaceVariant
                hint: Battery.status
                opens: "battery"
                onScrolled: by => by > 0 ? Brightness.increment() : Brightness.decrement()
            }
        }
    }
}
