import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.services

/**
 * IPC surface for the `aether` CLI: qs -c aether ipc call <target> <fn> [...]
 * Security note: there is deliberately NO unlock function — IPC can lock the
 * session but never unlock it. Unlock happens only through PAM on the lock UI.
 */
Scope {
    IpcHandler {
        target: "ping"
        function ping(): string {
            return "pong";
        }
    }

    IpcHandler {
        target: "drawers"
        function toggle(name: string): void {
            Visibilities.toggle(name, "");
        }
        function open(name: string): void {
            Visibilities.open(name, "");
        }
        function close(name: string): void {
            Visibilities.close(name);
        }
    }

    IpcHandler {
        target: "launcher"
        function open(mode: string): void {
            Visibilities.open("launcher", mode);
        }
    }

    IpcHandler {
        target: "lock"
        function lock(): void {
            Visibilities.locked = true;
        }
    }

    IpcHandler {
        target: "wallpaper"
        function set(path: string): void {
            WallpaperSvc.setWallpaper(path);
        }
        function random(): void {
            WallpaperSvc.random();
        }
    }

    IpcHandler {
        target: "scheme"
        function set(name: string): void {
            WallpaperSvc.setScheme(name);
        }
        function get(): string {
            return Theme.scheme.name;
        }
    }

    IpcHandler {
        target: "mpris"
        function playPause(): void {
            Players.playPause();
        }
        function next(): void {
            Players.next();
        }
        function previous(): void {
            Players.previous();
        }
    }

    IpcHandler {
        target: "notifs"
        function toggleDnd(): void {
            Notifs.toggleDnd();
        }
        function clear(): void {
            Notifs.clearAll();
        }
    }
}
