import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "LAYOUT"

        OptionChoice {
            label: "Position"
            options: ["left", "right", "top", "bottom"]
            names: ({ left: "Left", right: "Right", top: "Top", bottom: "Bottom" })
            current: Config.bar.position
            onSelected: v => Config.bar.position = v
        }
        OptionToggle {
            label: "Floating"
            desc: "Detach the bar from the screen edge with rounded corners"
            checked: Config.bar.floating
            onToggled: v => Config.bar.floating = v
        }
        OptionToggle {
            label: "Islands"
            desc: "Three separate pieces instead of one long bar"
            checked: Config.bar.islands
            onToggled: v => Config.bar.islands = v
        }
        OptionToggle {
            label: "Hide the bar"
            desc: "Until the pointer touches the edge of the screen"
            checked: Config.bar.hide === "always"
            onToggled: v => Config.bar.hide = v ? "always" : "never"
        }
        OptionSlider {
            label: "Thickness"
            value: Config.bar.size
            from: 32; to: 72; stepSize: 2
            fmt: v => `${Math.round(v)}px`
            onMoved: v => Config.bar.size = Math.round(v)
        }
    }

    SettingsGroup {
        title: "WHAT IS ON IT"

        component Part: ColumnLayout {
            id: part

            required property string which
            property alias title: heading.text

            Layout.fillWidth: true
            spacing: 2

            StyledText {
                id: heading
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }

            Repeater {
                model: Config.bar[part.which]

                RowLayout {
                    id: row

                    required property string modelData
                    required property int index
                    readonly property var module: BarModules.find(modelData)

                    Layout.fillWidth: true
                    visible: module !== null
                    spacing: 0

                    MaterialIcon {
                        Layout.rightMargin: Appearance.padding.normal
                        text: row.module?.icon ?? ""
                        font.pixelSize: Appearance.font.large
                        color: Theme.overSurfaceVariant
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: row.module?.name ?? ""
                    }
                    IconButton {
                        icon: "arrow_upward"
                        iconSize: Appearance.font.large
                        onClicked: BarModules.move(part.which, row.index, -1)
                    }
                    IconButton {
                        icon: "arrow_downward"
                        iconSize: Appearance.font.large
                        onClicked: BarModules.move(part.which, row.index, 1)
                    }
                    IconButton {
                        icon: "close"
                        iconSize: Appearance.font.large
                        onClicked: Config.bar[part.which] = Config.bar[part.which].filter((id, i) => i !== row.index)
                    }
                }
            }
        }

        Part {
            which: "start"
            title: ["left", "right"].includes(Config.bar.position) ? "At the top" : "On the left"
        }
        Part {
            which: "center"
            title: "In the middle"
        }
        Part {
            which: "end"
            title: ["left", "right"].includes(Config.bar.position) ? "At the bottom" : "On the right"
        }

        StyledText {
            text: "Add"
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }
        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            Repeater {
                model: BarModules.unused

                TextButton {
                    required property var modelData
                    icon: modelData.icon
                    text: modelData.name
                    onClicked: BarModules.add(modelData.id, "end")

                    Hint {
                        text: parent.modelData.desc ?? ""
                        side: Edges.Top
                    }
                }
            }
        }
    }

    SettingsGroup {
        title: "WORKSPACES"

        OptionChoice {
            label: "Style"
            options: ["dots", "numbers", "icons"]
            names: ({ dots: "Dots", numbers: "Numbers", icons: "Icons of the apps on them" })
            current: Config.bar.workspaceStyle
            onSelected: v => Config.bar.workspaceStyle = v
        }
        OptionSlider {
            label: "Workspace count"
            value: Config.bar.workspaceCount
            from: 1; to: 10; stepSize: 1
            fmt: v => `${Math.round(v)}`
            onMoved: v => Config.bar.workspaceCount = Math.round(v)
        }
    }

    SettingsGroup {
        title: "CLOCK AND BATTERY"

        OptionToggle {
            label: "24-hour clock"
            checked: Config.bar.clock24h
            onToggled: v => Config.bar.clock24h = v
        }
        OptionToggle {
            label: "Day next to the time"
            checked: Config.bar.showDate
            onToggled: v => Config.bar.showDate = v
        }
        OptionToggle {
            label: "Battery"
            desc: "Among the status icons"
            checked: Config.bar.showBattery
            onToggled: v => Config.bar.showBattery = v
        }
    }

    SettingsGroup {
        title: "YOUR OWN BUTTONS"

        Note {
            text: "The text is a command whose output the button shows, once or every few seconds. The JSON of Waybar's modules works, too. Icons are names from fonts.google.com/icons. Afterwards, add the button above."
        }
        OptionList {
            label: "Your own buttons"
            items: Config.bar.buttons
            fields: [{ key: "name", placeholder: "Name", part: 0.16 }, { key: "icon", placeholder: "Icon", part: 0.14 }, { key: "command", placeholder: "Command for a click", part: 0.3 }, { key: "text", placeholder: "Command for the text", part: 0.28 }, { key: "every", placeholder: "Seconds", part: 0.12, number: true }]
            onEdited: list => Config.bar.buttons = list
        }
    }
}
