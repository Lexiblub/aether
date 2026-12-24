import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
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
            label: "Find actions too"
            desc: "Lock, screenshot and so on, without typing > first"
            checked: Config.launcher.showActions
            onToggled: v => Config.launcher.showActions = v
        }
    }

    SettingsGroup {
        title: "NOTIFICATIONS"

        OptionSlider {
            label: "Popup timeout"
            value: Config.notifs.popupTimeout
            from: 2000; to: 15000; stepSize: 500
            fmt: v => `${(v / 1000).toFixed(1)}s`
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
            desc: "For notifications that support it"
            checked: Config.notifs.actionOnClick
            onToggled: v => Config.notifs.actionOnClick = v
        }
    }

    SettingsGroup {
        title: "ON-SCREEN DISPLAY"

        OptionSlider {
            label: "OSD timeout"
            value: Config.osd.timeout
            from: 500; to: 4000; stepSize: 100
            fmt: v => `${(v / 1000).toFixed(1)}s`
            onMoved: v => Config.osd.timeout = Math.round(v)
        }
    }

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

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
            text: "Entries flagged by password managers (x-kde-passwordManagerHint) are never stored — filtering happens in the watcher before anything reaches the history database."
        }

        StyledRect {
            implicitWidth: wipeText.implicitWidth + Appearance.padding.larger * 2
            implicitHeight: 36
            radius: Appearance.rounding.full
            color: Theme.alpha(Theme.error, 0.15)

            StyledText {
                id: wipeText
                anchors.centerIn: parent
                text: "Wipe clipboard history"
                color: Theme.error
                font.pixelSize: Appearance.font.small
            }
            StateLayer {
                layerColor: Theme.error
                onClicked: ClipboardSvc.wipe()
            }
        }
    }
}
