import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services

Scope {
    id: root

    property bool shown: Plugins.option("seasons", "shown", true)
    readonly property string choice: Plugins.option("seasons", "kind", "season")
    readonly property bool front: Plugins.option("seasons", "front", false)
    readonly property bool rests: Visibilities.locked || (!Plugins.option("seasons", "battery", false) && Battery.present && !Battery.pluggedIn)
    // Which one it is now, "" = none
    readonly property string kind: {
        if (choice === "season") {
            const month = (new Date().getMonth() + (parseFloat(Config.weather.latitude) < 0 ? 6 : 0)) % 12;
            return month < 2 || month === 11 ? "snow" : month < 5 ? "petals" : month < 8 ? "fireflies" : "leaves";
        }
        if (choice === "weather") {
            const code = Config.weather.enabled ? Weather.code : -1;
            return code >= 71 && code <= 77 || code === 85 || code === 86 ? "snow" : code >= 51 && code <= 67 || code >= 80 && code <= 82 || code >= 95 ? "rain" : "";
        }
        return choice;
    }

    function show(on: bool): void {
        shown = on;
        Plugins.setOption("seasons", "shown", on);
    }
    readonly property var actions: [
        { id: "seasons", name: "Snow and leaves", desc: "On or off", symbol: "ac_unit", words: "rain petals fireflies winter christmas", run: () => show(!shown) }
    ]
    readonly property var tiles: [
        { id: "seasons", name: "Snow and leaves", icon: () => "ac_unit", sub: () => !shown ? "Off" : rests ? "Rests on battery" : ({ snow: "Snow", rain: "Rain", leaves: "Leaves", petals: "Petals", fireflies: "Fireflies" })[kind] ?? "Dry outside", on: () => shown, run: () => show(!shown) }
    ]

    Variants {
        model: root.shown && !root.rests && root.kind ? Quickshell.screens : []

        PanelWindow {
            id: win
            required property var modelData
            readonly property var workspace: Hyprland.monitorFor(modelData)?.activeWorkspace ?? null
            readonly property bool covered: root.front ? workspace?.hasFullscreen ?? false : (workspace?.toplevels.values.length ?? 0) > 0

            screen: modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "aether-corners"
            WlrLayershell.layer: root.front ? WlrLayer.Overlay : WlrLayer.Bottom
            mask: Region {}             // clicks go through it
            visible: !covered

            Falling {
                anchors.fill: parent
                kind: root.kind
                running: win.visible
                count: Plugins.option("seasons", "count", 60)
            }
        }
    }
}
