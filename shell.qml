//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1

import QtQuick
import Quickshell
import qs.services
import qs.modules.background
import qs.modules.bar
import qs.modules.notifications
import qs.modules.osd
import qs.modules.launcher
import qs.modules.controlcenter
import qs.modules.session
import qs.modules.lock
import qs.modules.assistant
import qs.modules.capture
import qs.modules.settings
import qs.modules.shortcuts

ShellRoot {
    Background {}
    Bar {}
    NotificationPopups {}
    Osd {}
    Launcher {}
    ControlCenter {}
    SessionMenu {}
    CapturePanel {}
    Assistant {}
    LockScreen {}
    SettingsWindow {}
    Shortcuts {}
    IpcHandlers {}

    // These work in the background. Nothing on screen would start them.
    Component.onCompleted: [Power, Idle, KeyboardLight, ScreenRotation]
}
