//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.utils
import qs.widgets
import qs.modules.background
import qs.modules.bar
import qs.modules.notifications
import qs.modules.osd
import qs.modules.lock
import qs.modules.shortcuts

// The panels at the bottom come from here. Quickshell has to know the folders.
import qs.modules.assistant
import qs.modules.capture
import qs.modules.controlcenter
import qs.modules.dashboard
import qs.modules.desktop
import qs.modules.dock
import qs.modules.edges
import qs.modules.keys
import qs.modules.keyboard
import qs.modules.launcher
import qs.modules.media
import qs.modules.overview
import qs.modules.session
import qs.modules.settings
import qs.modules.switcher
import qs.modules.system
import qs.modules.tasks
import qs.modules.wallpaper
import qs.modules.welcome

ShellRoot {
    Background {}
    Bar {}
    Dock {}
    HotCorners {}
    ScreenCorners {}
    TouchEdges {}
    Flash {}
    LockScreen {}
    Shortcuts {}
    IpcHandlers {}

    // Everything below is only loaded while it is in use
    LazyLoader {
        active: Notifs.popups.length > 0 && !Visibilities.controlcenter     // it lists them, too
        NotificationPopups {}
    }
    LazyLoader {
        active: Indicator.visible
        Osd {}
    }
    LazyLoader {
        active: Indicator.spot !== null
        PointerRing {}
    }
    LazyLoader {
        active: Switcher.shown
        SwitcherPanel {}
    }
    LazyLoader {
        active: Capture.editing !== ""
        Editor {}
    }
    LazyLoader {
        active: Capture.pins.length > 0
        Pins {}
    }
    LazyLoader {
        active: Capture.drawing
        DrawOver {}
    }
    LazyLoader {
        active: Recorder.active && Recorder.region !== ""
        RecordFrame {}
    }
    LazyLoader {
        active: Config.security.passwordDialog && Auth.active
        PasswordDialog {}
    }
    PanelLoader { name: "launcher"; file: "launcher/Launcher.qml" }
    PanelLoader { name: "apps"; file: "launcher/AppGrid.qml"; remember: 20 }
    PanelLoader { name: "controlcenter"; file: "controlcenter/ControlCenter.qml" }
    PanelLoader { name: "dashboard"; file: "dashboard/Dashboard.qml" }
    PanelLoader { name: "session"; file: "session/SessionMenu.qml" }
    PanelLoader { name: "media"; file: "media/MediaPanel.qml" }
    PanelLoader { name: "capture"; file: "capture/Selector.qml"; remember: 5 }
    PanelLoader { name: "assistant"; file: "assistant/Assistant.qml" }
    PanelLoader { name: "overview"; file: "overview/Overview.qml" }
    PanelLoader { name: "keys"; file: "keys/Keys.qml"; remember: 5 }
    LazyLoader {
        active: ScreenKeyboard.open
        KeyboardWindow {}
    }
    LazyLoader {
        active: Config.desktop.widgets.length > 0
        DesktopWidgets {}
    }
    LazyLoader {
        active: Widgets.arranging
        WidgetEditor {}
    }
    LazyLoader {
        active: Config.desktop.icons
        DesktopIcons {}
    }
    LazyLoader {
        active: Screens.trial !== null
        KeepDialog {}
    }
    PanelLoader { name: "wallpaper"; file: "wallpaper/WallpaperPanel.qml"; remember: 10 }
    PanelLoader { name: "screens"; file: "system/ScreensPanel.qml"; remember: 5 }
    PanelLoader { name: "updates"; file: "system/UpdatesPanel.qml"; remember: 5 }
    PanelLoader { name: "tasks"; file: "tasks/TaskWindow.qml"; remember: 0 }
    PanelLoader { name: "settings"; file: "settings/SettingsWindow.qml"; remember: 0 }
    PanelLoader { name: "welcome"; file: "welcome/Welcome.qml"; remember: 0 }

    // Only on the very first start. The window removes the file
    FileView {
        path: Paths.firstStartFile
        printErrors: false
        onLoaded: Qt.callLater(() => Visibilities.open("welcome", ""))
    }

    // These work in the background. Nothing on screen would start them.
    property var background: [Power, Idle, Modes, LoginLook, KeyboardLight, ScreenRotation, Hooks,
        Config.plugins.on.length ? Plugins : null,
        Config.security.passwordDialog ? Auth : null,
        Config.appearance.apps.length || Config.appearance.templates.length ? AppThemes : null,
        Config.apps.restore ? Restore : null,
        Config.appearance.dayNight !== "off" ? Schemes : null,
        Config.power.autoBrightness ? AutoBrightness : null,
        Config.nightLight.when !== "off" ? NightLight : null,
        Config.filters.gray > 0 || Config.filters.invert || Config.filters.blind || Config.filters.soft > 0 ? Filters : null,
        Config.drives.watch ? Drives : null,
        Config.agenda.remind > 0 ? Agenda : null,
        Config.time.breakEvery > 0 ? Breaks : null,
        Config.time.screenTime ? ScreenTime : null]
}
