import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.config
import qs.services
import qs.widgets

/** Covers every screen until somebody touches something. */
Variants {
    id: root

    signal done()

    model: Quickshell.screens

    PanelWindow {
        id: win

        required property var modelData
        readonly property bool pictures: Plugins.option("saver", "show", "clock") === "pictures" && WallpaperSvc.all.length > 0

        screen: modelData
        color: "black"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aether-saver"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        anchors {
            left: true
            right: true
            top: true
            bottom: true
        }

        Component.onCompleted: WallpaperSvc.look()

        // Another place, or another picture, now and then
        Timer {
            interval: win.pictures ? 12000 : 20000
            running: true
            repeat: true
            triggeredOnStart: true
            onTriggered: {
                words.x = Math.random() * Math.max(0, win.width - words.width);
                words.y = Math.random() * Math.max(0, win.height - words.height);
                if (win.pictures)
                    picture.path = WallpaperSvc.pictureOf(WallpaperSvc.all[Math.floor(Math.random() * WallpaperSvc.all.length)]) || picture.path;
            }
        }

        Image {
            id: picture
            property string path: ""
            anchors.fill: parent
            visible: win.pictures
            source: path ? `file://${path.split("/").map(encodeURIComponent).join("/")}` : ""
            sourceSize: Qt.size(win.width, win.height)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 0.75 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 900
                }
            }
        }

        Column {
            id: words
            opacity: 0.8
            padding: 40
            Behavior on x {
                NumberAnimation {
                    duration: 4000
                    easing.type: Easing.InOutSine
                }
            }
            Behavior on y {
                NumberAnimation {
                    duration: 4000
                    easing.type: Easing.InOutSine
                }
            }

            SystemClock {
                id: clock
                precision: SystemClock.Minutes
            }
            StyledText {
                text: Qt.formatDateTime(clock.date, Config.bar.clock24h ? "HH:mm" : "h:mm")
                font.pixelSize: 120
                font.weight: 300
                color: win.pictures ? "white" : Theme.isDark ? Theme.primary : Theme.primaryContainer
            }
            StyledText {
                text: Qt.formatDateTime(clock.date, "dddd, d MMMM") + (Battery.present ? `   ·   ${Battery.percent}%` : "")
                font.pixelSize: 20
                color: win.pictures ? "white" : Qt.rgba(1, 1, 1, 0.6)
            }
        }

        MouseArea {
            property point first: Qt.point(-1, -1)
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.BlankCursor
            onPressed: root.done()
            onWheel: root.done()
            // The first position is not a movement, and a table that shakes is nobody
            onPositionChanged: event => {
                if (first.x < 0)
                    first = Qt.point(event.x, event.y);
                else if (Math.hypot(event.x - first.x, event.y - first.y) > 12)
                    root.done();
            }
        }
        Item {
            focus: true
            Keys.onPressed: event => {
                event.accepted = true;
                root.done();
            }
        }
    }
}
