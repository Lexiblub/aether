import QtQuick
import QtQuick.Layouts
import qs.config

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "LAYOUT"

        OptionChoice {
            label: "Position"
            options: ["left", "right", "top", "bottom"]
            current: Config.bar.position
            onSelected: v => Config.bar.position = v
        }

        OptionToggle {
            label: "Floating"
            desc: "Detach the bar from the screen edge with rounded corners"
            checked: Config.bar.floating
            onToggled: v => Config.bar.floating = v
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
        title: "WIDGETS"

        OptionToggle {
            label: "Workspaces"
            checked: Config.bar.showWorkspaces
            onToggled: v => Config.bar.showWorkspaces = v
        }
        OptionSlider {
            label: "Workspace count"
            value: Config.bar.workspaceCount
            from: 1; to: 10; stepSize: 1
            fmt: v => `${Math.round(v)}`
            onMoved: v => Config.bar.workspaceCount = Math.round(v)
        }
        OptionToggle {
            label: "Active window"
            checked: Config.bar.showActiveWindow
            onToggled: v => Config.bar.showActiveWindow = v
        }
        OptionToggle {
            label: "Media button"
            checked: Config.bar.showMedia
            onToggled: v => Config.bar.showMedia = v
        }
        OptionToggle {
            label: "System tray"
            checked: Config.bar.showTray
            onToggled: v => Config.bar.showTray = v
        }
        OptionToggle {
            label: "Status icons"
            checked: Config.bar.showStatusIcons
            onToggled: v => Config.bar.showStatusIcons = v
        }
        OptionToggle {
            label: "Battery"
            checked: Config.bar.showBattery
            onToggled: v => Config.bar.showBattery = v
        }
        OptionToggle {
            label: "Clock"
            checked: Config.bar.showClock
            onToggled: v => Config.bar.showClock = v
        }
        OptionToggle {
            label: "24-hour clock"
            checked: Config.bar.clock24h
            onToggled: v => Config.bar.clock24h = v
        }
    }
}
