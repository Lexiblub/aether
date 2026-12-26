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

// Everything that is not always there comes from here. Quickshell has to know the folders.
import qs.modules.assistant
import qs.modules.capture
import qs.modules.controlcenter
import qs.modules.dashboard
import qs.modules.desktop
import qs.modules.dock
import qs.modules.edges
import qs.modules.hints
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
    LockScreen {}
    Shortcuts {}
    IpcHandlers {}

    // Everything below is only there while it is in use
    LazyPart { file: "dock/Dock.qml"; active: Config.dock.enabled }
    LazyPart { file: "edges/HotCorners.qml"; active: !!(Config.corners.topLeft || Config.corners.topRight || Config.corners.bottomLeft || Config.corners.bottomRight) }
    LazyPart { file: "edges/ScreenCorners.qml"; active: Config.appearance.screenCorners > 0 }
    LazyPart { file: "edges/TouchEdges.qml"; active: Tablet.touch }
    LazyPart { file: "edges/Flash.qml"; active: Notifs.flashing }
    LazyPart { file: "edges/PointerRing.qml"; active: Indicator.spot !== null }
    LazyPart { file: "notifications/NotificationPopups.qml"; active: Notifs.popups.length > 0 && !Visibilities.controlcenter }      // it lists them, too
    LazyPart { file: "osd/Osd.qml"; active: Indicator.visible }
    LazyPart { file: "switcher/SwitcherPanel.qml"; active: Switcher.shown }
    LazyPart { file: "hints/WindowLetters.qml"; active: Hints.mode === "windows" }
    LazyPart { file: "hints/PointerKeys.qml"; active: Hints.mode === "pointer" }
    LazyPart { file: "keyboard/KeyboardWindow.qml"; active: ScreenKeyboard.open }
    LazyPart { file: "capture/Editor.qml"; active: Capture.editing !== "" }
    LazyPart { file: "capture/Pins.qml"; active: Capture.pins.length > 0 }
    LazyPart { file: "capture/DrawOver.qml"; active: Capture.drawing }
    LazyPart { file: "capture/CallLight.qml"; active: Capture.light || Config.capture.lightWithCamera && Privacy.camera }
    LazyPart { file: "capture/RecordFrame.qml"; active: Recorder.active && Recorder.region !== "" || Capture.longPart !== "" }
    LazyPart { file: "capture/LongPicture.qml"; active: Capture.longPart !== "" }
    LazyPart { file: "desktop/DesktopWidgets.qml"; active: Config.desktop.widgets.length > 0 }
    LazyPart { file: "desktop/WidgetEditor.qml"; active: Widgets.arranging }
    LazyPart { file: "desktop/DesktopIcons.qml"; active: Config.desktop.icons }
    LazyPart { file: "system/PasswordDialog.qml"; active: Config.security.passwordDialog && Auth.active }
    LazyPart { file: "system/Cleaning.qml"; active: Modes.cleaning }
    LazyPart { file: "system/KeepDialog.qml"; active: Screens.trial !== null }

    PanelLoader { name: "launcher"; file: "launcher/Launcher.qml" }
    PanelLoader { name: "apps"; file: "launcher/AppGrid.qml"; remember: 20 }
    PanelLoader { name: "qr"; file: "launcher/QrPanel.qml"; remember: 0 }
    PanelLoader { name: "controlcenter"; file: "controlcenter/ControlCenter.qml" }
    PanelLoader { name: "dashboard"; file: "dashboard/Dashboard.qml" }
    PanelLoader { name: "session"; file: "session/SessionMenu.qml" }
    PanelLoader { name: "media"; file: "media/MediaPanel.qml" }
    PanelLoader { name: "capture"; file: "capture/Selector.qml"; remember: 5 }
    PanelLoader { name: "sharing"; file: "capture/SharePicker.qml"; remember: 0 }
    PanelLoader { name: "assistant"; file: "assistant/Assistant.qml" }
    PanelLoader { name: "overview"; file: "overview/Overview.qml" }
    PanelLoader { name: "keys"; file: "keys/Keys.qml"; remember: 5 }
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

    // Hyprland's files read these options, too
    property string forHyprland: [Config.windows.ownWorkspaces, Config.windows.smartGaps, Config.windows.lidOff, Config.launcher.superKey, Config.input.gestures].join()
    property string lastForHyprland
    onForHyprlandChanged: {
        if (lastForHyprland)
            HyprConf.readAgain();
        lastForHyprland = forHyprland;
    }

    // These work in the background. Nothing on screen would start them.
    property var background: [Power, Idle, Modes, LoginLook, KeyboardLight, ScreenRotation, Hooks,
        Config.plugins.on.length ? Plugins : null,
        Config.modes.list.length ? OwnModes : null,
        Config.security.passwordDialog ? Auth : null,
        Config.appearance.apps.length || Config.appearance.templates.length ? AppThemes : null,
        Config.apps.restore ? Restore : null,
        Config.appearance.dayNight !== "off" ? Schemes : null,
        Config.power.autoBrightness ? AutoBrightness : null,
        Config.nightLight.when !== "off" ? NightLight : null,
        Config.filters.gray > 0 || Config.filters.invert || Config.filters.blind || Config.filters.soft > 0 ? Filters : null,
        Config.drives.watch || Config.drives.health || Config.drives.lowSpace > 0 ? Drives : null,
        Config.network.count ? Traffic : null,
        Config.network.vpn ? Vpn : null,
        Config.agenda.remind > 0 ? Agenda : null,
        Config.time.breakEvery > 0 ? Breaks : null,
        Config.sound.equalizer || Config.sound.cleanMicrophone ? SoundEffects : null,
        Config.time.screenTime ? ScreenTime : null]
}
