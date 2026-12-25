import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    // ----- which app opens what -----

    property var kinds: ({})        // { browser: { current, all: [".desktop file"] } }
    readonly property list<var> shown: [
        { id: "browser", name: "Web pages", symbol: "language" }, { id: "mail", name: "Mail", symbol: "mail" }, { id: "files", name: "Folders", symbol: "folder" },
        { id: "text", name: "Text and code", symbol: "edit_note" }, { id: "pdf", name: "PDF", symbol: "picture_as_pdf" }, { id: "pictures", name: "Pictures", symbol: "image" },
        { id: "videos", name: "Videos", symbol: "movie" }, { id: "music", name: "Music", symbol: "music_note" }, { id: "archives", name: "Archives", symbol: "folder_zip" }
    ]

    function appName(file: string): string {
        return Apps.find(file.replace(/\.desktop$/, ""))?.name ?? file.replace(/\.desktop$/, "");
    }

    Component.onCompleted: {
        reader.running = true;
        starters.running = true;
    }

    Process {
        id: reader
        command: [`${Paths.scripts}/default-apps.sh`, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = {};
                for (const line of text.split("\n")) {
                    const f = line.split("\t");
                    if (f.length > 2)
                        all[f[0]] = { current: f[1], all: f[2].split(" ").filter(a => a) };
                }
                page.kinds = all;
            }
        }
    }
    Process {
        id: writer
        onExited: reader.running = true
    }

    SettingsGroup {
        title: "DEFAULT APPS"

        Repeater {
            model: page.shown

            OptionSelect {
                id: kind
                required property var modelData
                readonly property var mine: page.kinds[modelData.id] ?? ({ current: "", all: [] })

                enabled: mine.all.length > 0
                label: modelData.name
                entries: mine.all.map(a => ({ name: page.appName(a), app: Apps.find(a.replace(/\.desktop$/, ""))?.icon ?? "", value: a }))
                current: mine.current
                shown: mine.current ? page.appName(mine.current) : mine.all.length ? "Not set" : "No app for this"
                onSelected: v => {
                    writer.command = [`${Paths.scripts}/default-apps.sh`, "set", kind.modelData.id, v];
                    writer.running = true;
                }
            }
        }
        OptionText {
            label: "Terminal"
            placeholder: "The first one found"
            value: Config.apps.terminal
            onEdited: v => Config.apps.terminal = v
        }
    }

    // ----- what starts after the login -----

    property list<var> others: []       // { file, name, on }

    Process {
        id: starters
        command: [`${Paths.scripts}/autostart.sh`, "list"]
        stdout: StdioCollector {
            onStreamFinished: page.others = text.split("\n").filter(l => l).map(l => l.split("\t")).map(f => ({ file: f[0], name: f[1], on: f[2] === "on" }))
        }
    }
    Process {
        id: starter
        onExited: starters.running = true
    }

    SettingsGroup {
        title: "AFTER THE LOGIN"

        Repeater {
            model: HyprConf.autostart.length

            RowLayout {
                id: row
                required property int index
                readonly property var entry: HyprConf.autostart[index] ?? ({ command: "" })

                function set(what): void {
                    HyprConf.change("autostart", HyprConf.autostart.map((e, i) => i === index ? Object.assign({}, e, what) : e));
                }

                Layout.fillWidth: true
                spacing: Appearance.padding.small

                StyledTextField {
                    Layout.fillWidth: true
                    text: row.entry.command
                    placeholderText: "Command"
                    onEditingFinished: {
                        if (text !== row.entry.command)
                            row.set({ command: text });
                    }
                }
                StyledSwitch {
                    checked: row.entry.on !== false
                    onClicked: row.set({ on: checked })
                }
                IconButton {
                    icon: "delete"
                    onClicked: HyprConf.change("autostart", HyprConf.autostart.filter((e, i) => i !== row.index))
                }
            }
        }
        RowLayout {
            spacing: Appearance.padding.small
            TextButton {
                id: adder
                icon: "add"
                text: "Add an app"
                onClicked: menu.open(adder, page.appMenu())
            }
            TextButton {
                icon: "terminal"
                text: "Add a command"
                onClicked: HyprConf.change("autostart", [...HyprConf.autostart, { command: "", on: true }])
            }
        }
        OptionToggle {
            label: "Open the apps from last time again"
            desc: "On the same workspaces, terminals in the same folder"
            checked: Config.apps.restore
            onToggled: v => Config.apps.restore = v
        }
        OptionToggle {
            label: "Start what other desktops start, too"
            desc: "Many apps add themselves to the list below. If you start Hyprland with uwsm, that already happens"
            checked: Config.apps.autostart
            onToggled: v => Config.apps.autostart = v
        }
        Repeater {
            model: Config.apps.autostart ? page.others : []

            OptionToggle {
                required property var modelData
                label: modelData.name || modelData.file
                checked: modelData.on
                onToggled: v => {
                    starter.command = [`${Paths.scripts}/autostart.sh`, "set", modelData.file, v ? "on" : "off"];
                    starter.running = true;
                }
            }
        }
    }

    function appMenu(): var {
        const letters = {};
        for (const app of [...DesktopEntries.applications.values].filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name)))
            (letters[app.name[0].toUpperCase()] = letters[app.name[0].toUpperCase()] ?? []).push({
                name: app.name, app: app.icon,
                run: () => HyprConf.change("autostart", [...HyprConf.autostart, { command: app.command.map(a => /[^\w@%+=:,./-]/.test(a) ? `'${a.replace(/'/g, "'\\''")}'` : a).join(" "), on: true }])
            });
        return Object.keys(letters).map(l => ({ name: `${l}  ·  ${letters[l].length}`, entries: letters[l] }));
    }

    ContextMenu {
        id: menu
    }
}
