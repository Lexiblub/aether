import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "POPUPS"

        OptionChoice {
            label: "Where they appear"
            options: ["top-left", "top", "top-right", "bottom-left", "bottom", "bottom-right"]
            names: ({ "top-left": "Top left", top: "Top", "top-right": "Top right", "bottom-left": "Bottom left", bottom: "Bottom", "bottom-right": "Bottom right" })
            current: Config.notifs.position
            onSelected: v => Config.notifs.position = v
        }
        OptionSlider {
            label: "How long they stay"
            value: Config.notifs.popupTimeout
            from: 2000; to: 15000; stepSize: 500
            fmt: v => `${(v / 1000).toFixed(1)} s`
            onMoved: v => Config.notifs.popupTimeout = Math.round(v)
        }
        OptionSlider {
            label: "Popups at once"
            value: Config.notifs.maxVisible
            from: 1; to: 8; stepSize: 1
            fmt: v => `${Math.round(v)}`
            onMoved: v => Config.notifs.maxVisible = Math.round(v)
        }
        OptionToggle {
            label: "Click opens the app"
            desc: "Otherwise a click only puts the popup away"
            checked: Config.notifs.actionOnClick
            onToggled: v => Config.notifs.actionOnClick = v
        }
        OptionText {
            label: "Sound"
            placeholder: "Leave empty for silence, or: default, or a sound file"
            value: Config.notifs.sound
            onEdited: v => Config.notifs.sound = v
        }
        TextButton {
            icon: "notifications"
            text: "Try it"
            onClicked: Quickshell.execDetached(["notify-send", "--app-name=Aether", "Hello", "This is what a notification looks like."])
        }
    }

    SettingsGroup {
        title: "IN THE CONTROL CENTER"

        OptionToggle {
            label: "Group them by app"
            checked: Config.notifs.group
            onToggled: v => Config.notifs.group = v
        }
        OptionSlider {
            label: "Remember the ones that are gone"
            value: Config.notifs.past
            from: 0; to: 200; stepSize: 10
            fmt: v => v > 0 ? `the last ${Math.round(v)}` : "no"
            onMoved: v => Config.notifs.past = Math.round(v)
        }
        Note {
            text: "Only until you log out. They are never written to the disk."
        }
    }

    SettingsGroup {
        title: "WHEN IT SHOULD BE QUIET"

        OptionToggle {
            label: "Quiet hours"
            desc: "No popups at night. Very urgent ones, such as an empty battery, still show"
            checked: Config.notifs.quietHours
            onToggled: v => Config.notifs.quietHours = v
        }
        RowLayout {
            Layout.fillWidth: true
            enabled: Config.notifs.quietHours
            opacity: enabled ? 1 : 0.4
            spacing: Appearance.padding.large

            OptionText {
                label: "From"
                placeholder: "22:00"
                value: Config.notifs.quietFrom
                onEdited: v => Config.notifs.quietFrom = v || "22:00"
            }
            OptionText {
                label: "Until"
                placeholder: "07:00"
                value: Config.notifs.quietTo
                onEdited: v => Config.notifs.quietTo = v || "07:00"
            }
        }
        OptionToggle {
            label: "Quiet while you share your screen"
            desc: "So that nobody else reads your messages"
            checked: Config.notifs.quietWhileSharing
            onToggled: v => Config.notifs.quietWhileSharing = v
        }
        OptionToggle {
            label: "Quiet while something fills the screen"
            desc: "Games and films"
            checked: Config.notifs.quietInFullscreen
            onToggled: v => Config.notifs.quietInFullscreen = v
        }
    }

    SettingsGroup {
        title: "APPS"

        Note {
            text: Config.notifs.rules.length ? "" : "Every app may show popups. To change that, use the three dots at a notification in the control center."
            visible: text !== ""
        }
        Repeater {
            model: Config.notifs.rules

            RowLayout {
                id: row
                required property var modelData
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                AppIcon {
                    name: Windows.icon(row.modelData.app)
                    symbol: "notifications"
                }
                StyledText {
                    Layout.fillWidth: true
                    text: row.modelData.app
                }
                StyledText {
                    text: [({ quiet: "No popups", never: "Never" })[row.modelData.show], row.modelData.sound === false ? "Silent" : ""].filter(t => t).join(", ")
                    color: Theme.overSurfaceVariant
                    font.pixelSize: Appearance.font.small
                }
                IconButton {
                    icon: "delete"
                    onClicked: Config.notifs.rules = Config.notifs.rules.filter(r => r !== row.modelData)
                }
            }
        }
    }

    SettingsGroup {
        title: "VOLUME AND BRIGHTNESS MESSAGES"

        OptionSlider {
            label: "How long the volume shows"
            value: Config.osd.timeout
            from: 500; to: 4000; stepSize: 100
            fmt: v => `${(v / 1000).toFixed(1)} s`
            onMoved: v => Config.osd.timeout = Math.round(v)
        }
        OptionToggle {
            label: "Say when Caps Lock goes on or off"
            checked: Config.osd.capsLock
            onToggled: v => Config.osd.capsLock = v
        }
    }
}
