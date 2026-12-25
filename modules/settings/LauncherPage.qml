import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "LAUNCHER"

        OptionSlider {
            label: "Max results"
            value: Config.launcher.maxResults
            from: 4; to: 16; stepSize: 1
            fmt: v => `${Math.round(v)}`
            onMoved: v => Config.launcher.maxResults = Math.round(v)
        }

        OptionSlider {
            label: "Width"
            value: Config.launcher.width
            from: 420; to: 800; stepSize: 20
            fmt: v => `${Math.round(v)}px`
            onMoved: v => Config.launcher.width = Math.round(v)
        }

        OptionToggle {
            label: "The Super key alone opens it"
            desc: "Super + Space keeps working"
            checked: Config.launcher.superKey
            onToggled: v => Config.launcher.superKey = v
        }

        OptionToggle {
            label: "Show what it can search"
            desc: "The row of symbols below the search field"
            checked: Config.launcher.showModes
            onToggled: v => Config.launcher.showModes = v
        }

        OptionToggle {
            label: "Find actions too"
            desc: "Lock, screenshot and so on, without typing > first"
            checked: Config.launcher.showActions
            onToggled: v => Config.launcher.showActions = v
        }

        OptionToggle {
            label: "Show what is in it"
            desc: "Beside the list, while you search for files or in what you copied"
            checked: Config.launcher.preview
            onToggled: v => Config.launcher.preview = v
        }
        OptionToggle {
            label: "Insert what you choose"
            desc: "Emoji, snippets and old copies go right into the window you are in. Otherwise they are only copied."
            checked: Config.launcher.insert
            onToggled: v => Config.launcher.insert = v
        }

        OptionToggle {
            label: "Currencies in the calculator"
            desc: "Asks frankfurter.dev for the exchange rates of the European Central Bank, once a day"
            checked: Config.launcher.currency
            onToggled: v => Config.launcher.currency = v
        }

        OptionText {
            label: "Search the web with"
            placeholder: "https://duckduckgo.com/?q="
            value: Config.launcher.searchUrl
            onEdited: v => Config.launcher.searchUrl = v || "https://duckduckgo.com/?q="
        }

        OptionText {
            label: "Terminal"
            placeholder: "Leave empty for the first one found"
            value: Config.apps.terminal
            onEdited: v => Config.apps.terminal = v
        }
    }

    SettingsGroup {
        title: "APPS THAT IT DOES NOT SHOW"
        visible: Config.apps.hidden.length > 0

        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small
            Repeater {
                model: Config.apps.hidden
                TextButton {
                    required property string modelData
                    icon: "undo"
                    text: Apps.find(modelData)?.name ?? modelData
                    onClicked: Config.apps.hidden = Config.apps.hidden.filter(a => a !== modelData)
                }
            }
        }
        Note {
            text: "Click on one to have it back."
        }
    }

    SettingsGroup {
        title: "SNIPPETS"

        Note {
            text: "Texts that you need often. Type a comma in the launcher and then a part of the name. {date} and {time} are filled in."
        }

        OptionList {
            label: "Snippets"
            items: Config.launcher.snippets
            fields: [{ key: "name", placeholder: "Name", part: 0.3 }, { key: "text", placeholder: "Text", part: 0.7 }]
            onEdited: list => Config.launcher.snippets = list
        }
    }

    SettingsGroup {
        title: "YOUR OWN COMMANDS"

        Note {
            text: "Put a script into ~/.config/aether/commands and make it executable, and the launcher finds it. Lines like these at its top say how it is shown:\n\n#!/bin/sh\n# name: Back up my files\n# desc: To the external drive\n# icon: backup\n# terminal: yes"
        }
    }
}
