import Quickshell.Hyprland
import QtQuick
import qs.services

/** How this workspace arranges its windows. */
BarButton {
    id: root

    property string layout: ""

    readonly property var symbols: ({ dwindle: "auto_awesome_mosaic", master: "view_sidebar", scrolling: "view_carousel", monocle: "crop_square", "lua:grid": "grid_view", "lua:center": "width_normal" })

    icon: symbols[layout] ?? "auto_awesome_mosaic"
    hint: `Windows: ${layout.replace("lua:", "")}`
    onClicked: Windows.nextLayout()
    onRightClicked: Visibilities.toggle("launcher", "%")

    function look(): void {
        Hypr.json("activeworkspace", ws => layout = ws.tiledLayout ?? "");
    }
    Component.onCompleted: look()

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged(): void {
            root.look();
        }
        function onRawEvent(event): void {
            if (event.name === "configreloaded")
                root.look();
        }
    }
    Connections {
        target: Windows
        function onLayoutChanged(): void {
            root.look();
        }
    }
}
