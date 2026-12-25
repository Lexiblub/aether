import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "LOCK SCREEN"

        OptionToggle {
            label: "Show clock"
            checked: Config.lock.showClock
            onToggled: v => Config.lock.showClock = v
        }
        OptionToggle {
            label: "Blur wallpaper"
            checked: Config.lock.blurWallpaper
            onToggled: v => Config.lock.blurWallpaper = v
        }
    }

    SettingsGroup {
        title: "SESSION"

        OptionToggle {
            label: "Confirm destructive actions"
            desc: "Log out, reboot and shutdown need a second click"
            checked: Config.session.confirmActions
            onToggled: v => Config.session.confirmActions = v
        }
        OptionText {
            label: "Logout command"
            placeholder: "Leave empty to let Hyprland exit"
            value: Config.session.logoutCommand
            onEdited: v => Config.session.logoutCommand = v
        }
    }

    SettingsGroup {
        title: "CLIPBOARD"

        OptionSlider {
            label: "History size"
            value: Config.clipboard.maxItems
            from: 50; to: 1000; stepSize: 50
            fmt: v => `${Math.round(v)} items`
            onMoved: v => Config.clipboard.maxItems = Math.round(v)
        }

        Note {
            text: "Entries flagged by password managers (x-kde-passwordManagerHint) are never stored — filtering happens in the watcher before anything reaches the history database."
        }

        TextButton {
            text: "Wipe clipboard history"
            icon: "delete_sweep"
            kind: "danger"
            onClicked: ClipboardSvc.wipe()
        }
    }
}
