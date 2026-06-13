import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

StyledRect {
    id: root

    property string connectingTo: ""

    implicitHeight: col.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.surfaceContainerLow

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.small

        RowLayout {
            Layout.fillWidth: true
            StyledText {
                text: Network.scanning ? "Scanning..." : "Networks"
                font.pixelSize: Appearance.font.small
                color: Theme.onSurfaceVariant
            }
            Item { Layout.fillWidth: true }
            IconButton {
                icon: "refresh"
                iconSize: Appearance.font.large
                onClicked: Network.scan()
            }
        }

        Repeater {
            model: Network.networks.slice(0, 8)

            ColumnLayout {
                id: netRow

                required property var modelData

                Layout.fillWidth: true
                spacing: Appearance.padding.small

                StyledRect {
                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: Appearance.rounding.normal
                    color: netRow.modelData.active ? Theme.primaryContainer : "transparent"

                    StateLayer {
                        onClicked: {
                            if (netRow.modelData.active)
                                Network.disconnect();
                            else if (netRow.modelData.secure)
                                root.connectingTo = root.connectingTo === netRow.modelData.ssid ? "" : netRow.modelData.ssid;
                            else
                                Network.connect(netRow.modelData.ssid, "");
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Appearance.padding.normal
                        anchors.rightMargin: Appearance.padding.normal
                        spacing: Appearance.padding.normal

                        MaterialIcon {
                            text: Icons.wifi(netRow.modelData.signal, true)
                            font.pixelSize: Appearance.font.large
                            color: netRow.modelData.active ? Theme.onPrimaryContainer : Theme.onSurfaceVariant
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: netRow.modelData.ssid
                            color: netRow.modelData.active ? Theme.onPrimaryContainer : Theme.onSurface
                        }
                        MaterialIcon {
                            visible: netRow.modelData.secure
                            text: "lock"
                            font.pixelSize: Appearance.font.normal
                            color: netRow.modelData.active ? Theme.onPrimaryContainer : Theme.onSurfaceVariant
                        }
                    }
                }

                // Password prompt (sent to nmcli via stdin, never argv)
                RowLayout {
                    visible: root.connectingTo === netRow.modelData.ssid
                    Layout.fillWidth: true
                    spacing: Appearance.padding.small

                    StyledTextField {
                        id: pwField
                        Layout.fillWidth: true
                        echoMode: TextInput.Password
                        placeholderText: "Password"
                        onAccepted: {
                            Network.connect(netRow.modelData.ssid, text);
                            text = "";
                            root.connectingTo = "";
                        }
                    }
                    IconButton {
                        icon: "arrow_forward"
                        onClicked: {
                            Network.connect(netRow.modelData.ssid, pwField.text);
                            pwField.text = "";
                            root.connectingTo = "";
                        }
                    }
                }
            }
        }

        StyledText {
            visible: Network.networks.length === 0 && !Network.scanning
            text: "No networks found"
            color: Theme.onSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
    }
}
