import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    Component.onCompleted: {
        Plugins.look();
        Extras.look();
    }

    SettingsGroup {
        title: "EXTENSIONS"

        Note {
            text: "They add things to Aether that not everybody needs. Those that are off cost nothing. An extension is a program that can do everything you can do, so only switch on what you trust."
        }

        Repeater {
            model: Plugins.list

            ColumnLayout {
                id: row
                required property var modelData
                readonly property bool on: Config.plugins.on.includes(modelData.id)
                readonly property string problem: Plugins.problems[modelData.id] ?? ""
                readonly property var missing: modelData.own ? null : Extras.missingFor(modelData.id)

                Layout.fillWidth: true
                spacing: Appearance.padding.small

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Appearance.padding.normal

                    MaterialIcon {
                        text: row.modelData.icon
                        color: row.on ? Theme.primary : Theme.overSurfaceVariant
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: row.modelData.name
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: [row.modelData.description, row.modelData.needs ? `Needs ${row.modelData.needs}.` : "", row.modelData.own && row.modelData.author ? `By ${row.modelData.author}.` : ""].filter(t => t).join(" ")
                            wrapMode: Text.Wrap
                            font.pixelSize: Appearance.font.small
                            color: Theme.overSurfaceVariant
                        }
                    }
                    IconButton {
                        visible: row.modelData.own
                        icon: "folder_open"
                        iconSize: Appearance.font.large
                        onClicked: Apps.openWith(row.modelData.folder)
                    }
                    StyledSwitch {
                        checked: row.on
                        onClicked: Plugins.set(row.modelData.id, checked)
                    }
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: row.problem !== ""
                    text: row.problem
                    wrapMode: Text.Wrap
                    maximumLineCount: 6
                    font.family: Appearance.font.mono
                    font.pixelSize: Appearance.font.small
                    color: Theme.error
                }
                RowLayout {
                    Layout.leftMargin: 30
                    visible: row.on && row.missing !== null
                    spacing: Appearance.padding.normal
                    TextButton {
                        implicitHeight: 30
                        icon: row.missing?.state === "aur" ? "open_in_new" : "download"
                        text: row.missing?.state === "aur" ? `Look at ${row.missing.packages} in the AUR` : `Install ${row.missing?.packages ?? ""}`
                        onClicked: row.missing.state === "aur" ? Apps.openWith(`https://aur.archlinux.org/packages/${row.missing.packages}`) : Extras.install(row.missing.name)
                    }
                }
                RowLayout {
                    Layout.leftMargin: 30
                    visible: row.on && !!row.modelData.widget && !row.problem
                    TextButton {
                        implicitHeight: 30
                        icon: "add"
                        text: "Put it on the desktop"
                        onClicked: Widgets.add(`plugin:${row.modelData.id}`, "")
                    }
                }
                Loader {
                    Layout.fillWidth: true
                    Layout.leftMargin: 30
                    active: row.on && !!row.modelData.settings && !row.problem
                    visible: active
                    source: row.modelData.settings
                }
            }
        }

        StyledText {
            visible: Plugins.looked && Plugins.list.length === 0
            text: "There are none"
            color: Theme.overSurfaceVariant
        }

        Note {
            text: `More of them go into ${Paths.shortenHome(Paths.config)}/plugins, or: aether plugin add <address of a git repository>. docs/EXTENDING.md tells how to write one.`
        }
    }

    SettingsGroup {
        title: "WHEN SOMETHING HAPPENS"

        Note {
            text: "Run a command of yours when something happens. For example: when the screen is locked, playerctl pause. All that Aether can do is a command, too: aether do nightLight. Some events tell more in $AETHER_VALUE, such as the name of the network."
        }

        OptionList {
            label: "Commands"
            items: Config.hooks.commands
            fields: [
                { key: "event", placeholder: "When?", part: 2, choices: Hooks.events.map(e => ({ name: e.name, value: e.id })) },
                { key: "command", placeholder: "Command", part: 3 }
            ]
            onEdited: list => Config.hooks.commands = list
        }
    }
}
