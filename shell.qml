//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1

import QtQuick
import Quickshell
import qs.services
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
import qs.modules.launcher
import qs.modules.session
import qs.modules.settings

ShellRoot {
    Background {}
    Bar {}
    NotificationPopups {}
    Osd {}
    LockScreen {}
    Shortcuts {}
    IpcHandlers {}

    // Everything below is only loaded while it is in use
    PanelLoader { name: "launcher"; file: "launcher/Launcher.qml" }
    PanelLoader { name: "controlcenter"; file: "controlcenter/ControlCenter.qml" }
    PanelLoader { name: "session"; file: "session/SessionMenu.qml" }
    PanelLoader { name: "capture"; file: "capture/CapturePanel.qml" }
    PanelLoader { name: "assistant"; file: "assistant/Assistant.qml" }
    PanelLoader { name: "settings"; file: "settings/SettingsWindow.qml"; remember: 0 }

    // These work in the background. Nothing on screen would start them.
    Component.onCompleted: [Power, Idle, KeyboardLight, ScreenRotation]
}
