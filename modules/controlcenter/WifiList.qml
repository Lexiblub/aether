import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

StyledRect {
    id: root

    property string askFor: ""     // network whose password field is open

    function choose(net): void {
        askFor = "";
        if (net.active)
            Network.disconnect();
        else if (net.saved || !net.secure)
            Network.connect(net.ssid, "");
        else
            askFor = net.ssid;
    }

    Connections {
        target: Network

        // The saved password is wrong or outdated: ask for a new one
        function onFailedChanged(): void {
            if (Network.failed && Network.error === "Wrong password")
                root.askFor = Network.failed;
        }
    }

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
                color: Theme.overSurfaceVariant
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
                readonly property string message: Network.connecting === modelData.ssid ? "Connecting…"
                    : Network.failed === modelData.ssid ? Network.error : ""

                Layout.fillWidth: true
                spacing: Appearance.padding.small

                StyledRect {
                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: Appearance.rounding.normal
                    color: netRow.modelData.active ? Theme.primaryContainer : "transparent"

                    StateLayer {
                        onClicked: root.choose(netRow.modelData)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Appearance.padding.normal
                        anchors.rightMargin: Appearance.padding.normal
                        spacing: Appearance.padding.normal

                        MaterialIcon {
                            text: Icons.wifi(netRow.modelData.signal, true)
                            font.pixelSize: Appearance.font.large
                            color: netRow.modelData.active ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: netRow.modelData.ssid
                            color: netRow.modelData.active ? Theme.overPrimaryContainer : Theme.overSurface
                        }
                        StyledText {
                            visible: text.length > 0
                            text: netRow.message
                            font.pixelSize: Appearance.font.small
                            color: Network.connecting ? Theme.overSurfaceVariant : Theme.error
                        }
                        MaterialIcon {
                            visible: netRow.modelData.secure
                            text: "lock"
                            font.pixelSize: Appearance.font.normal
                            color: netRow.modelData.active ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                        }
                    }
                }

                // Password prompt (sent to nmcli via stdin, never argv)
                RowLayout {
                    visible: root.askFor === netRow.modelData.ssid && !netRow.modelData.enterprise
                    Layout.fillWidth: true
                    spacing: Appearance.padding.small

                    onVisibleChanged: {
                        if (visible)
                            pwField.forceActiveFocus();
                    }

                    function submit(): void {
                        Network.connect(netRow.modelData.ssid, pwField.text);
                        pwField.text = "";
                        root.askFor = "";
                    }

                    StyledTextField {
                        id: pwField
                        Layout.fillWidth: true
                        echoMode: TextInput.Password
                        placeholderText: "Password"
                        onAccepted: parent.submit()
                    }
                    IconButton {
                        icon: "arrow_forward"
                        onClicked: parent.submit()
                    }
                }

                // Company and university networks need more than a password
                StyledText {
                    visible: root.askFor === netRow.modelData.ssid && netRow.modelData.enterprise
                    Layout.fillWidth: true
                    Layout.leftMargin: Appearance.padding.normal
                    wrapMode: Text.Wrap
                    text: "This network needs a user name. Set it up once with nm-connection-editor; after that you can connect here."
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
        }

        StyledText {
            visible: Network.networks.length === 0 && !Network.scanning
            text: "No networks found"
            color: Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
    }
}
