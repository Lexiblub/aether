import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Panel {
    id: win
    required property var main
    readonly property var vpn: Vpn.list.find(v => v.own === "tailscale") ?? null

    name: "tailscale"
    implicitWidth: 480
    Component.onCompleted: Vpn.refresh()

    // It takes a moment until the others are there
    Connections {
        target: win
        function onVpnChanged(): void {
            win.main.look();
        }
    }

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: "Tailscale"
                font.pixelSize: Appearance.font.large
                font.weight: 600
            }
            StyledSwitch {
                enabled: win.vpn !== null && Vpn.busy === ""
                on: win.vpn?.on ?? false
                onClicked: Vpn.toggle(win.vpn)
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            wrapMode: Text.Wrap
            text: win.main.problem || (win.main.state === "NeedsLogin" ? "Log in once, in a terminal: sudo tailscale up --operator=$USER" : Vpn.error)
            color: Theme.overSurfaceVariant
        }
        ListView {
            id: view
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 440)
            visible: win.vpn?.on ?? false
            clip: true
            spacing: 2
            model: Rows {
                of: win.main.list
            }

            delegate: Item {
                id: row
                required property int index
                readonly property var one: win.main.list[index] ?? ({ name: "", system: "", address: "" })

                width: view.width
                implicitHeight: 52

                StateLayer {
                    radius: Appearance.rounding.small
                    onClicked: {
                        const d = row.one;
                        menu.open(row, [
                            { name: "Copy its address", symbol: "content_copy", run: () => Apps.copy(d.address) },
                            { name: "Copy its name", symbol: "badge", run: () => Apps.copy(d.name) },
                            ...(d.self ? [] : [
                                { name: "Log in with SSH", symbol: "terminal", run: () => Apps.terminal(["ssh", d.address], false) },
                                { name: "Send a file", symbol: "upload_file", run: () => picker.choose(`Send to ${d.name}`, [], file => win.main.send(d, file)) }
                            ]),
                            ...(d.exit ? [{ line: true, name: "Into the internet through it", symbol: "public", checked: d.through, run: () => win.main.go(d.through ? null : d) }] : [])
                        ]);
                    }
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.rightMargin: Appearance.padding.normal
                    spacing: Appearance.padding.normal

                    MaterialIcon {
                        text: win.main.symbol(row.one)
                        color: row.one.on ? Theme.primary : Theme.outline
                        fill: row.one.on ? 1 : 0
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        StyledText {
                            Layout.fillWidth: true
                            text: row.one.name
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: row.one.self ? "This laptop" : row.one.on ? row.one.system : "Not here now"
                            color: Theme.overSurfaceVariant
                            font.pixelSize: Appearance.font.small
                        }
                    }
                    MaterialIcon {
                        visible: row.one.through ?? false
                        text: "public"
                        color: Theme.primary
                    }
                    StyledText {
                        text: row.one.address
                        color: Theme.overSurfaceVariant
                        font.pixelSize: Appearance.font.small
                    }
                }
            }
        }
    }
    ContextMenu {
        id: menu
    }
    FilePicker {
        id: picker
    }
}
