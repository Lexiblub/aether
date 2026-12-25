import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    readonly property var actions: Actions.choices()

    SettingsGroup {
        title: "OVERVIEW AND ALT + TAB"

        OptionToggle {
            label: "Show what is in the windows"
            desc: "While you switch with Alt + Tab. Otherwise only their icons"
            checked: Config.windows.switcherPictures
            onToggled: v => Config.windows.switcherPictures = v
        }
        OptionToggle {
            label: "Moving pictures in the overview"
            desc: "Videos keep playing there. Costs some battery"
            checked: Config.windows.overviewLive
            onToggled: v => Config.windows.overviewLive = v
        }
    }

    SettingsGroup {
        title: "WORKSPACES"

        OptionToggle {
            label: "Own workspaces for each screen"
            desc: "Super + 1 to 0 then go to the workspaces 1 to 10 of the screen in use, and each screen keeps showing its own"
            checked: Config.windows.ownWorkspaces
            onToggled: v => {
                Config.windows.ownWorkspaces = v;
                HyprConf.readAgain();
            }
        }
        OptionToggle {
            label: "The whole screen for a window that is alone"
            desc: "No gaps, border and round corners around it"
            checked: Config.windows.smartGaps
            onToggled: v => {
                Config.windows.smartGaps = v;
                HyprConf.readAgain();
            }
        }
        OptionToggle {
            label: "Say which workspace it is"
            desc: "For a moment, when you go to another one. Good if you hide the bar"
            checked: Config.osd.workspace
            onToggled: v => Config.osd.workspace = v
        }
    }

    SettingsGroup {
        title: "ARRANGEMENTS"

        Note {
            text: "Apps that open together, each in its place. Open them once, give that a name and save it. Later, get it all back from here, from the launcher, with a key or with one of your modes. What is open already only moves to its place."
        }
        Repeater {
            model: Arrangements.list

            RowLayout {
                id: arrangement
                required property var modelData
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                MaterialIcon {
                    text: "space_dashboard"
                    color: Theme.primary
                }
                StyledText {
                    text: arrangement.modelData.name
                    font.weight: 600
                }
                Row {
                    Layout.fillWidth: true
                    Layout.leftMargin: Appearance.padding.normal
                    spacing: 6
                    clip: true

                    Repeater {
                        model: arrangement.modelData.windows

                        AppIcon {
                            required property var modelData
                            name: Windows.icon(modelData.app)
                            size: 20
                        }
                    }
                }
                TextButton {
                    text: "Open"
                    onClicked: Arrangements.open(arrangement.modelData.name)
                }
                IconButton {
                    icon: "save"
                    onClicked: Arrangements.save(arrangement.modelData.name)
                    Hint { text: "Replace it with what is open now" }
                }
                IconButton {
                    icon: "delete"
                    onClicked: Arrangements.remove(arrangement.modelData.name)
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            StyledTextField {
                id: arrangementName
                Layout.fillWidth: true
                placeholderText: "Name, such as Work"
                onAccepted: keep.clicked()
            }
            TextButton {
                id: keep
                icon: "add"
                text: "Save what is open now"
                enabled: arrangementName.text.trim() !== ""
                onClicked: {
                    Arrangements.save(arrangementName.text);
                    arrangementName.text = "";
                }
            }
        }
    }

    SettingsGroup {
        title: "DOCK"

        OptionToggle {
            label: "Dock"
            desc: "Your favorite apps and the running ones, at an edge of the screen"
            checked: Config.dock.enabled
            onToggled: v => Config.dock.enabled = v
        }
        OptionChoice {
            enabled: Config.dock.enabled
            label: "Edge of the dock"
            options: ["bottom", "left", "right", "top"]
            current: Config.dock.position
            onSelected: v => Config.dock.position = v
        }
        OptionChoice {
            enabled: Config.dock.enabled
            label: "Hide the dock"
            options: ["never", "windows", "always"]
            names: ({ never: "Never", windows: "While there are windows", always: "Until the pointer touches the edge" })
            current: Config.dock.hide
            onSelected: v => Config.dock.hide = v
        }
        OptionSlider {
            enabled: Config.dock.enabled
            label: "Size of the dock"
            value: Config.dock.iconSize
            from: 28; to: 80; stepSize: 2
            fmt: v => `${Math.round(v)}px`
            onMoved: v => Config.dock.iconSize = Math.round(v)
        }
        OptionToggle {
            enabled: Config.dock.enabled
            label: "Button for all apps"
            checked: Config.dock.launcher
            onToggled: v => Config.dock.launcher = v
        }
        OptionToggle {
            enabled: Config.dock.enabled
            label: "Count unread notifications"
            checked: Config.dock.badges
            onToggled: v => Config.dock.badges = v
        }
    }

    SettingsGroup {
        title: "CORNERS OF THE SCREEN"

        Note {
            text: "What happens when the pointer goes into a corner."
        }
        Repeater {
            model: [["topLeft", "Top left"], ["topRight", "Top right"], ["bottomLeft", "Bottom left"], ["bottomRight", "Bottom right"]]

            OptionSelect {
                required property var modelData
                label: modelData[1]
                entries: actions
                current: Config.corners[modelData[0]]
                shown: Actions.find(current)?.name ?? "Nothing"
                onSelected: v => Config.corners[modelData[0]] = v
            }
        }
    }

    SettingsGroup {
        title: "DROP-DOWN TERMINAL AND SCRATCHPADS"

        OptionSlider {
            label: "Height of the drop-down terminal"
            value: Config.windows.dropdownHeight
            from: 0.2; to: 1
            onMoved: v => Config.windows.dropdownHeight = v
        }
        Note {
            text: "A scratchpad is a place on top of the other windows for one app that you need often, such as a music player. Give it a key with: aether do scratchpad <name>"
        }
        OptionList {
            label: "Scratchpads"
            items: Config.windows.scratchpads
            fields: [{ key: "name", placeholder: "Name", part: 0.3 }, { key: "command", placeholder: "Command that opens the app", part: 0.7 }]
            onEdited: list => Config.windows.scratchpads = list
        }
    }

    SettingsGroup {
        title: "RULES FOR APPS"

        Note {
            text: HyprConf.rules.length ? "What you chose with \"always like this\" in the window menu (Super + X)."
                : "None yet. Open the window menu with Super + X in a window and choose \"always like this\"."
        }
        Repeater {
            model: HyprConf.rules

            RowLayout {
                id: row
                required property var modelData
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                AppIcon {
                    name: Windows.icon(row.modelData.app ?? "")
                }
                StyledText {
                    Layout.fillWidth: true
                    text: `${Windows.app(row.modelData.app ?? "")?.name ?? row.modelData.app}:  ${Object.keys(row.modelData).filter(k => k !== "app" && k !== "title").map(k => row.modelData[k] === true ? k : `${k} ${JSON.stringify(row.modelData[k])}`).join(", ").replace(/_/g, " ")}`
                }
                IconButton {
                    icon: "delete"
                    onClicked: HyprConf.changeNow("rules", HyprConf.rules.filter(r => r !== row.modelData))
                }
            }
        }
    }
}
