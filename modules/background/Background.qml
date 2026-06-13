import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win

        required property var modelData

        // Previous wallpaper stays underneath while the new one fades in on top
        property string prevSource: ""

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

        Image {
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            source: win.prevSource
        }

        Image {
            id: front
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            source: WallpaperSvc.current ? "file://" + WallpaperSvc.current : ""
            opacity: status === Image.Ready ? 1 : 0
            onStatusChanged: if (status === Image.Ready) settle.restart()

            Behavior on opacity {
                NumberAnimation { duration: Appearance.anim.slow }
            }
        }

        Timer {
            id: settle
            interval: Appearance.anim.slow + 100
            onTriggered: win.prevSource = front.source
        }
    }
}
