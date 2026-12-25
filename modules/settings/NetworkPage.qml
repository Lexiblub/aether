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

            ColumnLayout {
                id: entry
                required property var modelData
                property var more: null         // { limited, secret } once it is unfolded
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                RowLayout {
                    id: row
                    readonly property var modelData: entry.modelData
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
                        icon: "tune"
                        active: entry.more !== null
                        onClicked: {
                            if (active)
                                entry.more = null;
                            else
                                Network.ask(row.modelData, facts => entry.more = facts);
                        }
                        Hint {
                            text: "More about this network"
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
                ColumnLayout {
                    visible: entry.more !== null
                    Layout.fillWidth: true
                    Layout.leftMargin: Appearance.padding.larger
                    Layout.bottomMargin: Appearance.padding.normal

                    OptionToggle {
                        label: "Prefer it"
                        desc: "If the laptop knows several networks at one place, it takes this one"
                        checked: entry.modelData.first
                        onToggled: v => Network.prefer(entry.modelData, v)
                    }
                    OptionToggle {
                        label: "Limited"
                        desc: "Its data costs money, as on a phone. Aether and other programs hold back with downloads that can wait"
                        checked: entry.more?.limited ?? false
                        onToggled: v => {
                            Network.setLimited(entry.modelData, v);
                            entry.more = Object.assign({}, entry.more, { limited: v });
                        }
                    }
                    OptionToggle {
                        label: "Hide the real hardware address"
                        desc: "This network sees another one than all others do, so nobody can follow the laptop around. From the next time on that you connect"
                        checked: entry.more?.secret ?? false
                        onToggled: v => {
                            Network.setPrivate(entry.modelData, v);
                            entry.more = Object.assign({}, entry.more, { secret: v });
                        }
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
        title: "DATA"
        Component.onCompleted: Traffic.read()

        OptionToggle {
            label: "Count how much data each network uses"
            desc: "Stays on this laptop"
            checked: Config.network.count
            onToggled: v => {
                Config.network.count = v;
                Traffic.read();
            }
        }
        OptionSlider {
            visible: Config.network.count
            label: "Tell me when a limited network used"
            value: Config.network.limit
            from: 0; to: 100; stepSize: 1
            fmt: v => v > 0 ? `${Math.round(v)} GB in a month` : "Never"
            onMoved: v => Config.network.limit = Math.round(v)
        }
        RowLayout {
            visible: Config.network.count && Traffic.list.length > 0
            StyledText {
                Layout.fillWidth: true
                text: "This month"
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
            StyledText {
                Layout.preferredWidth: 110
                horizontalAlignment: Text.AlignRight
                text: "Received"
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
            StyledText {
                Layout.preferredWidth: 110
                horizontalAlignment: Text.AlignRight
                text: "Sent"
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
            StyledText {
                Layout.preferredWidth: 130
                horizontalAlignment: Text.AlignRight
                text: "Month before"
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }
        Repeater {
            model: Config.network.count ? Traffic.list : []

            RowLayout {
                id: used
                required property var modelData
                Layout.fillWidth: true

                StyledText {
                    Layout.fillWidth: true
                    text: used.modelData.name
                    color: used.modelData.name === Traffic.network ? Theme.primary : Theme.overSurface
                }
                StyledText {
                    Layout.preferredWidth: 110
                    horizontalAlignment: Text.AlignRight
                    text: SystemStats.fmtBytes(used.modelData.down)
                }
                StyledText {
                    Layout.preferredWidth: 110
                    horizontalAlignment: Text.AlignRight
                    text: SystemStats.fmtBytes(used.modelData.up)
                }
                StyledText {
                    Layout.preferredWidth: 130
                    horizontalAlignment: Text.AlignRight
                    text: used.modelData.before ? SystemStats.fmtBytes(used.modelData.before) : "–"
                    color: Theme.overSurfaceVariant
                }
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
        OptionSelect {
            visible: Vpn.list.length > 0 || Config.network.vpn !== ""
            label: "Switch on by itself"
            desc: "In every network that you do not trust"
            entries: [{ name: "None", value: "" }, ...Vpn.list.map(v => ({ name: v.name, value: v.id }))]
            current: Config.network.vpn
            onSelected: v => Config.network.vpn = v
        }
        OptionToggle {
            visible: Config.network.vpn !== "" && Vpn.place !== ""
            label: Vpn.place === "Cable" ? "Trust networks with a cable" : `Trust this network: ${Vpn.place}`
            desc: "Here it stays off, unless you switch it on"
            checked: Config.network.trusted.includes(Vpn.place)
            onToggled: v => Config.network.trusted = v ? [...Config.network.trusted, Vpn.place] : Config.network.trusted.filter(p => p !== Vpn.place)
        }
        Flow {
            id: trusted
            readonly property var others: [...Config.network.trusted].filter(p => p !== Vpn.place)
            Layout.fillWidth: true
            visible: Config.network.vpn !== "" && others.length > 0
            spacing: Appearance.padding.small
            StyledText {
                height: 36
                verticalAlignment: Text.AlignVCenter
                text: "You also trust"
                color: Theme.overSurfaceVariant
            }
            Repeater {
                model: trusted.others
                TextButton {
                    required property string modelData
                    kind: "tonal"
                    icon: "close"
                    text: modelData
                    onClicked: Config.network.trusted = Config.network.trusted.filter(p => p !== modelData)
                }
            }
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
