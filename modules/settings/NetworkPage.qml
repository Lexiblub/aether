import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets
import "../../utils/Qr.js" as Qr

ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    property var shared: null       // the network whose code is shown: { name, password }

    Component.onCompleted: {
        Network.inspect();
        Vpn.refresh();
        Hotspot.refresh();
    }

    Connections {
        target: Network
        function onConnectedChanged(): void {
            Network.inspect();
        }
    }

    FilePicker {
        id: picker
    }

    SettingsGroup {
        title: "NOW"

        component Fact: RowLayout {
            property string name
            property string value

            Layout.fillWidth: true
            visible: value !== ""

            StyledText {
                Layout.preferredWidth: 180
                text: parent.name
                color: Theme.overSurfaceVariant
            }
            StyledText {
                Layout.fillWidth: true
                text: parent.value
            }
            IconButton {
                icon: "content_copy"
                iconSize: Appearance.font.normal
                onClicked: {
                    Quickshell.clipboardText = parent.value;
                    Indicator.say("content_copy", "Copied");
                }
            }
        }

        Fact {
            name: "Connected to"
            value: Network.ssid || (Network.ethernet ? "Cable" : "Nothing")
        }
        Fact {
            name: "Address"
            value: Network.details.address ?? ""
        }
        Fact {
            name: "Address (IPv6)"
            value: Network.details.address6 ?? ""
        }
        Fact {
            name: "Router"
            value: Network.details.gateway ?? ""
        }
        Fact {
            name: "Name servers"
            value: Network.details.dns ?? ""
        }
        Fact {
            name: "Hardware address"
            value: Network.details.mac ?? ""
        }
    }

    SettingsGroup {
        title: "SAVED WI-FI NETWORKS"

        Repeater {
            model: Network.saved

            RowLayout {
                id: row
                required property var modelData
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                StyledText {
                    Layout.fillWidth: true
                    text: row.modelData.name
                    color: row.modelData.name === Network.ssid ? Theme.primary : Theme.overSurface
                }
                TextButton {
                    implicitHeight: 30
                    kind: row.modelData.auto ? "tonal" : "plain"
                    icon: row.modelData.auto ? "check" : ""
                    text: "Connect by itself"
                    onClicked: Network.setAuto(row.modelData, !row.modelData.auto)
                }
                IconButton {
                    icon: "qr_code_2"
                    active: page.shared?.name === row.modelData.name
                    onClicked: {
                        if (active)
                            page.shared = null;
                        else
                            Network.secret(row.modelData.id, password => page.shared = { name: row.modelData.name, password });
                    }
                    Hint {
                        text: "Show a code that a phone can scan to join"
                    }
                }
                IconButton {
                    icon: "delete"
                    onClicked: Network.remove(row.modelData)
                    Hint {
                        text: "Forget it"
                    }
                }
            }
        }
        Note {
            visible: Network.saved.length === 0
            text: "None yet. Connect to one in the control center."
        }
        RowLayout {
            visible: page.shared !== null
            Layout.alignment: Qt.AlignHCenter
            spacing: Appearance.padding.large

            QrCode {
                text: page.shared ? Qr.wifiText(page.shared.name, page.shared.password, page.shared.password ? "WPA" : "nopass") : ""
            }
            ColumnLayout {
                StyledText {
                    text: page.shared?.name ?? ""
                    font.weight: 600
                }
                StyledText {
                    text: page.shared?.password ?? ""
                    font.family: Appearance.font.mono
                    color: Theme.overSurfaceVariant
                }
            }
        }
    }

    SettingsGroup {
        title: "NAME SERVERS"

        readonly property var known: ({ "": "From the network", "1.1.1.1 1.0.0.1 2606:4700:4700::1111": "Cloudflare", "9.9.9.9 149.112.112.112 2620:fe::fe": "Quad9", "94.140.14.14 94.140.15.15 2a10:50c0::ad1:ff": "AdGuard, blocks ads", "8.8.8.8 8.8.4.4 2001:4860:4860::8888": "Google" })
        id: dns

        OptionChoice {
            label: "Who turns names into addresses"
            desc: "For the network that you are connected to. Some hotels and companies need their own"
            options: Object.keys(dns.known)
            names: dns.known
            current: Network.details.ownDns ?? ""
            onSelected: v => Network.setDns(v)
        }
        OptionText {
            label: "Another one"
            placeholder: "Addresses with spaces between them"
            value: dns.known[Network.details.ownDns ?? ""] === undefined ? Network.details.ownDns : ""
            onEdited: v => {
                if (v)
                    Network.setDns(v);
            }
        }
    }

    SettingsGroup {
        title: "VPN"

        Repeater {
            model: Vpn.list

            RowLayout {
                id: vpn
                required property var modelData
                Layout.fillWidth: true

                OptionToggle {
                    label: vpn.modelData.name
                    desc: vpn.modelData.kind === "Program" ? "" : vpn.modelData.kind
                    checked: vpn.modelData.on
                    onToggled: Vpn.toggle(vpn.modelData)
                }
                IconButton {
                    visible: !vpn.modelData.own
                    icon: "delete"
                    onClicked: Vpn.remove(vpn.modelData)
                }
            }
        }
        Note {
            visible: text !== ""
            color: Theme.error
            text: Vpn.error
        }
        TextButton {
            icon: "add"
            text: "Add one from a file"
            onClicked: picker.choose("The file of your VPN", ["VPN (*.conf *.ovpn)"], file => Vpn.add(file))
        }
        Note {
            text: "WireGuard files end in .conf. For .ovpn files install networkmanager-openvpn. Tailscale, Mullvad, WARP and NordVPN show up here when their program is installed."
        }
    }

    SettingsGroup {
        title: "HOTSPOT"
        visible: Hotspot.possible

        OptionToggle {
            label: "Share the internet over Wi-Fi"
            desc: Hotspot.error || "The internet has to come from a cable, because the Wi-Fi card is busy then"
            checked: Hotspot.on
            onToggled: Hotspot.toggle()
        }
        OptionText {
            label: "Name of the hotspot"
            placeholder: Hotspot.wantedName
            value: Config.network.hotspotName
            onEdited: v => Config.network.hotspotName = v
        }
        OptionText {
            visible: Hotspot.password !== ""
            label: "Password of the hotspot"
            placeholder: "At least 8 characters"
            value: Hotspot.password
            onEdited: v => Hotspot.setPassword(v)
        }
    }

    SettingsGroup {
        title: "MORE"

        OptionToggle {
            label: "Tell me when a network wants a login"
            desc: "Such as in hotels and trains. Then opens its page"
            checked: Config.network.portal
            onToggled: v => Config.network.portal = v
        }
    }
}
