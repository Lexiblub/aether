import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

ColumnLayout {
    id: page

    property string opened: ""          // the id of the one whose options you see
    // "extensions/Mail": somebody wants to see that one
    readonly property string asked: Visibilities.settingsPage.split("/").slice(1).join("/")
    readonly property var shown: Plugins.list.filter(p => (find.what !== "on" || Config.plugins.on.includes(p.id)) && find.words.every(w => `${p.name} ${p.description}`.toLowerCase().includes(w)))

    function openAsked(): void {
        opened = Plugins.list.find(p => p.name === asked)?.id ?? opened;
    }

    onAskedChanged: openAsked()
    spacing: Appearance.padding.large

    Component.onCompleted: {
        Plugins.look();
        Extras.look();
        openAsked();
    }

    SettingsGroup {
        title: "EXTENSIONS"

        Note {
            text: "They add things to Aether that not everybody needs. Those that are off cost nothing. An extension is a program that can do everything you can do, so only switch on what you trust."
        }

        RowLayout {
            id: find
            property string what: "all"
            readonly property var words: field.typed.toLowerCase().split(/\s+/).filter(w => w)

            Layout.fillWidth: true
            spacing: Appearance.padding.small
            StyledTextField {
                id: field
                Layout.fillWidth: true
                placeholderText: `Find one of ${Plugins.list.length}`
            }
            Repeater {
                model: [{ id: "all", name: "All" }, { id: "on", name: `On: ${Plugins.active.length}` }]
                TextButton {
                    required property var modelData
                    kind: find.what === modelData.id ? "filled" : "tonal"
                    text: modelData.name
                    onClicked: find.what = modelData.id
                }
            }
        }

        Repeater {
            model: page.shown

            ColumnLayout {
                id: row
                required property var modelData
                readonly property string label: modelData.name      // see showOption() in SettingsWindow
                readonly property bool on: Config.plugins.on.includes(modelData.id)
                readonly property bool more: on && (!!modelData.settings || !!modelData.widget) && !problem
                readonly property bool open: more && page.opened === modelData.id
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

                        TapHandler {
                            enabled: row.more
                            onTapped: page.opened = row.open ? "" : row.modelData.id
                        }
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
                    IconButton {
                        visible: row.more
                        icon: row.open ? "expand_less" : "expand_more"
                        onClicked: page.opened = row.open ? "" : row.modelData.id
                        Hint { text: row.open ? "Less" : "Its options" }
                    }
                    StyledSwitch {
                        on: row.on
                        onClicked: {
                            Plugins.set(row.modelData.id, checked);
                            if (checked)
                                page.opened = row.modelData.id;
                        }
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
                    visible: row.open && !!row.modelData.widget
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
                    active: row.open && !!row.modelData.settings
                    visible: active
                    source: row.modelData.settings
                    onStatusChanged: if (status === Loader.Error)
                        Plugins.mistakes = Object.assign({}, Plugins.mistakes, { [row.modelData.id]: Qt.createComponent(row.modelData.settings).errorString().replace(/file:\/\/\S*\//g, "").trim() })
                }
            }
        }

        StyledText {
            visible: Plugins.looked && page.shown.length === 0
            text: "There is none"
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
