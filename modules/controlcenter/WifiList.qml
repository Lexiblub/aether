import Quickshell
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
        if (Network.connecting)
            return;
        askFor = "";
        if (net.active)
            Network.disconnect();
        else if (net.saved || !net.secure)
            Network.connect(net.ssid, "");
        else
            askFor = net.ssid;
    }

    Component.onCompleted: Network.look(true)
    Component.onDestruction: {
        Network.look(false);
        Network.failed = "";
    }

    Connections {
        target: Network

        // The saved password is wrong or outdated: ask for a new one
        function onFailedChanged(): void {
            if (Network.failed && Network.error.startsWith("Wrong password"))
                root.askFor = Network.failed;
        }
    }

    implicitHeight: col.implicitHeight + Appearance.padding.large * 2
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerLow)

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.small

        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: "Networks nearby"
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
            IconButton {
                icon: "add"
                iconSize: Appearance.font.large
                active: hidden.visible
                onClicked: hidden.visible = !hidden.visible
                Hint {
                    text: "A network that hides its name"
                }
            }
            IconButton {
                icon: "settings"
                iconSize: Appearance.font.large
                onClicked: Visibilities.open("settings", "network")
                Hint {
                    text: "Addresses, saved networks, VPN and hotspot"
                }
            }
        }

        // Wants a login on a web page, as in hotels
        TextButton {
            Layout.fillWidth: true
            visible: Network.portal
            kind: "filled"
            icon: "captive_portal"
            text: "Log in to this network"
            onClicked: {
                Visibilities.close("controlcenter");
                Network.openPortal();
            }
        }

        RowLayout {
            id: hidden
            Layout.fillWidth: true
            visible: false
            spacing: Appearance.padding.small
            onVisibleChanged: {
                if (visible)
                    hiddenName.forceActiveFocus();
            }

            function submit(): void {
                if (!hiddenName.text)
                    return;
                Network.connectHidden(hiddenName.text, hiddenPassword.text);
                hiddenPassword.clear();
                visible = false;
            }

            StyledTextField {
                id: hiddenName
                Layout.fillWidth: true
                placeholderText: "Name"
                onAccepted: hiddenPassword.forceActiveFocus()
            }
            StyledTextField {
                id: hiddenPassword
                Layout.fillWidth: true
                echoMode: TextInput.Password
                placeholderText: "Password"
                onAccepted: hidden.submit()
            }
            IconButton {
                icon: "arrow_forward"
                onClicked: hidden.submit()
            }
        }

        Repeater {
            // By name, so that a finished scan doesn't replace the field you are typing in
            model: ScriptModel {
                values: Network.networks.map(n => n.ssid)
            }

            ColumnLayout {
                id: netRow

                required property string modelData
                readonly property var net: Network.networks.find(n => n.ssid === modelData) ?? {}
                readonly property bool active: net.active ?? false
                readonly property string message: Network.connecting === modelData ? "Connecting…"
                    : Network.failed === modelData ? Network.error : ""

                Layout.fillWidth: true
                spacing: Appearance.padding.small

                StyledRect {
                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: Appearance.rounding.normal
                    color: netRow.active ? Theme.primaryContainer : "transparent"

                    StateLayer {
                        onClicked: root.choose(netRow.net)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Appearance.padding.normal
                        anchors.rightMargin: Appearance.padding.normal
                        spacing: Appearance.padding.normal

                        MaterialIcon {
                            text: Icons.wifi(netRow.net.signal ?? 0, true)
                            font.pixelSize: Appearance.font.large
                            color: netRow.active ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: netRow.modelData
                            color: netRow.active ? Theme.overPrimaryContainer : Theme.overSurface
                        }
                        StyledText {
                            visible: text.length > 0
                            text: netRow.message
                            font.pixelSize: Appearance.font.small
                            color: Network.connecting ? Theme.overSurfaceVariant : Theme.error
                        }
                        MaterialIcon {
                            visible: netRow.net.secure ?? false
                            text: "lock"
                            font.pixelSize: Appearance.font.normal
                            color: netRow.active ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                        }
                    }
                }

                // Password prompt (sent to nmcli via stdin, never argv)
                RowLayout {
                    visible: root.askFor === netRow.modelData && !netRow.net.enterprise
                    Layout.fillWidth: true
                    spacing: Appearance.padding.small

                    onVisibleChanged: {
                        pwField.clear();
                        if (visible)
                            pwField.forceActiveFocus();
                    }

                    function submit(): void {
                        Network.connect(netRow.modelData, pwField.text);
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
                ColumnLayout {
                    id: company
                    visible: root.askFor === netRow.modelData && (netRow.net.enterprise ?? false)
                    Layout.fillWidth: true
                    spacing: Appearance.padding.small

                    onVisibleChanged: {
                        if (visible)
                            user.forceActiveFocus();
                    }

                    function submit(): void {
                        Network.connectCompany(netRow.modelData, user.text, secret.text, server.text);
                        secret.clear();
                        root.askFor = "";
                    }

                    StyledTextField {
                        id: user
                        Layout.fillWidth: true
                        placeholderText: "User name, often with @ and the domain"
                        onAccepted: secret.forceActiveFocus()
                    }
                    StyledTextField {
                        id: secret
                        Layout.fillWidth: true
                        echoMode: TextInput.Password
                        placeholderText: "Password"
                        onAccepted: server.forceActiveFocus()
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        StyledTextField {
                            id: server
                            Layout.fillWidth: true
                            placeholderText: "Name of its server, such as radius.example.edu"
                            onAccepted: company.submit()
                        }
                        IconButton {
                            icon: "arrow_forward"
                            onClicked: company.submit()
                        }
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: server.text === ""
                        wrapMode: Text.Wrap
                        text: "Without the name of the server, anyone could pretend to be this network and get your password. The help pages of your company or university have it."
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                }
            }
        }

        StyledText {
            visible: Network.networks.length === 0
            text: Network.wifiEnabled ? "Looking for networks…" : "Wi-Fi is off"
            color: Theme.overSurfaceVariant
            font.pixelSize: Appearance.font.small
        }
    }
}
