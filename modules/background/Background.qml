import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services
import qs.widgets

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win

        required property var modelData

        screen: modelData
        color: Theme.surface
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "aether-wallpaper"
        exclusionMode: ExclusionMode.Ignore
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Loader {
            anchors.fill: parent
            active: picture.path === ""
            sourceComponent: DrawnWallpaper {
                kind: WallpaperSvc.drawingFor(win.modelData.name)
            }
        }
        Wallpaper {
            id: picture
            anchors.fill: parent
            path: WallpaperSvc.pictureFor(win.modelData.name)
            density: win.devicePixelRatio
        }
        Loader {
            anchors.fill: parent
            active: Config.wallpaper.dim > 0
            sourceComponent: Rectangle {
                color: Qt.rgba(0, 0, 0, Config.wallpaper.dim)
            }
        }

        PressArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton     // a finger counts as the left one
            onUsed: (button, x, y) => {
                if (button !== Qt.RightButton)
                    return;
                spot.x = x;
                spot.y = y;
                menu.open(spot, menu.list);
            }
        }

        Item {
            id: spot
            width: 1
            height: 1
        }

        ContextMenu {
            id: menu
            side: Edges.Bottom | Edges.Right

            readonly property var list: [
                { name: "Wallpaper and colors", symbol: "wallpaper", run: () => Visibilities.open("wallpaper", "") },
                { name: "Another picture", symbol: "shuffle", run: () => WallpaperSvc.next() },
                { name: Theme.isDark ? "Light colors" : "Dark colors", symbol: Theme.isDark ? "light_mode" : "dark_mode", run: () => Schemes.toggleDark() },
                { name: "Widgets", symbol: "widgets", line: true, run: () => Widgets.arranging = true },
                { name: "Icons on the desktop", symbol: "desktop_windows", checked: Config.desktop.icons, run: () => Config.desktop.icons = !Config.desktop.icons },
                { name: "Displays", symbol: "monitor", line: true, run: () => Visibilities.open("settings", "displays") },
                { name: "Terminal", symbol: "terminal", run: () => Apps.terminal([], false) },
                { name: "Settings", symbol: "settings", run: () => Visibilities.open("settings", "") }
            ]
        }
    }
}
