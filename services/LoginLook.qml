pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/** Keeps the login screen in the same colors, if you have the one of Aether. */
Singleton {
    id: root

    property bool installed: false

    // This file is only there if 'aether login-screen install' ran
    FileView {
        path: "/var/lib/aether-greeter/look/keyboard"
        printErrors: false
        onLoaded: {
            root.installed = true;
            soon.start();
        }
    }

    readonly property var looks: [Theme.scheme.name, Theme.isDark, Theme.primary, WallpaperSvc.current, Session.faceVersion, Config.bar.clock24h, KeyboardLayout.list.join(",")]
    onLooksChanged: {
        if (installed && !Theme.borrowed)
            soon.restart();
    }

    Timer {
        id: soon
        interval: 10000
        onTriggered: Quickshell.execDetached([`${Paths.scripts}/login-screen.sh`, "sync"])
    }
}
