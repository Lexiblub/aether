import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.services

/**
 * IPC surface for the `aether` CLI: aether ipc <target> <fn> [...]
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
        target: "do"

        function run(id: string, arg: string): string {
            return Actions.run(id, arg) ? "ok" : Actions.find(id) ? "locked" : "unknown";
        }
        function list(): string {
            return Actions.usable().map(a => [a.id, a.name, a.desc ?? ""].join("\t")).join("\n");
        }
    }

    IpcHandler {
        target: "drawers"
        function toggle(name: string): void {
            if (!Actions.run(name, ""))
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
        function open(mode: string): string {
            Visibilities.open("launcher", mode);
            return Visibilities.launcher ? "ok" : "locked";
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
            Schemes.set(name);
        }
        function get(): string {
            return Theme.scheme.name;
        }
    }

    IpcHandler {
        target: "brightness"
        function up(): void {
            Brightness.increment();
        }
        function down(): void {
            Brightness.decrement();
        }
        function set(percent: int): void {
            Brightness.set(percent / 100);
        }
    }

    IpcHandler {
        target: "light"
        function up(): void {
            KeyboardLight.increment();
        }
        function down(): void {
            KeyboardLight.decrement();
        }
        function toggle(): void {
            KeyboardLight.toggle();
        }
        function set(percent: int): void {
            KeyboardLight.set(percent / 100);
        }
    }

    IpcHandler {
        target: "rotation"
        function toggleAuto(): void {
            ScreenRotation.toggleAuto();
        }
        function rotate(orientation: string): void {
            Config.rotation.auto = false; // or the sensor would turn it back
            ScreenRotation.rotate(orientation);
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
