import Quickshell.Widgets
import QtQuick
import qs.config
import qs.services

/** A picture that changes nicely. The second copy of it only exists while it changes. */
Item {
    id: root

    property string path: ""
    property real density: 1        // pixels of the screen for each point
    property string shown: ""       // the one that is completely there
    property string next: ""

    readonly property int fill: ({ crop: Image.PreserveAspectCrop, fit: Image.PreserveAspectFit, stretch: Image.Stretch, center: Image.Pad, tile: Image.Tile })[Config.wallpaper.fit] ?? Image.PreserveAspectCrop
    readonly property string how: Appearance.anim.speed > 0 ? Config.wallpaper.change : "none"

    onPathChanged: {
        if (!shown || how === "none" || !path) {
            next = "";
            shown = path;
        } else if (path !== shown) {
            next = path;
        }
    }

    component Picture: Image {
        property string file: ""
        width: root.width
        height: root.height
        source: file ? `file://${file.split("/").map(encodeURIComponent).join("/")}` : ""
        fillMode: root.fill
        asynchronous: true
        // A picture for a cinema does not have to be in memory in its full size
        sourceSize: root.fill === Image.PreserveAspectCrop && width > 0 ? Qt.size(Math.ceil(width * root.density), Math.ceil(height * root.density)) : undefined
    }

    Picture {
        id: old
        file: root.shown
        x: root.how === "slide" && change.item ? -root.width * change.item.progress : 0
        onStatusChanged: {
            if (status !== Image.Loading && file === root.next)
                root.next = "";
        }
    }

    Loader {
        id: change
        anchors.fill: parent
        active: root.next !== "" && root.width > 0

        sourceComponent: Item {
            id: stage
            property real progress: 0

            // Grows out of the middle, large enough for the corners in the end
            readonly property real size: Math.hypot(root.width, root.height) * progress

            NumberAnimation on progress {
                id: play
                running: false
                from: 0
                to: 1
                duration: Appearance.anim.slow * 1.8
                easing.type: Easing.InOutCubic
                onFinished: {
                    // Exactly the same picture lies under it now. When that is ready, this one goes
                    if (root.shown === root.next)
                        root.next = "";
                    else
                        root.shown = root.next;
                }
            }

            Loader {
                anchors.fill: parent
                sourceComponent: root.how === "grow" ? grow : plain
            }

            Component {
                id: grow
                Item {
                    ClippingRectangle {
                        anchors.centerIn: parent
                        width: stage.size
                        height: stage.size
                        radius: stage.size / 2
                        color: "transparent"

                        Picture {
                            x: (stage.size - root.width) / 2
                            y: (stage.size - root.height) / 2
                            file: root.next
                            onStatusChanged: play.running = status === Image.Ready
                            Component.onCompleted: play.running = status === Image.Ready
                        }
                    }
                }
            }
            Component {
                id: plain
                Item {
                    // One more around it, because a loader stretches what it holds
                    Item {
                        clip: root.how === "wipe"
                        width: root.how === "wipe" ? root.width * stage.progress : root.width
                        height: root.height
                        opacity: root.how === "fade" ? stage.progress : 1
                        x: root.how === "slide" ? root.width * (1 - stage.progress) : 0

                        Picture {
                            file: root.next
                            onStatusChanged: play.running = status === Image.Ready
                            Component.onCompleted: play.running = status === Image.Ready
                        }
                    }
                }
            }
        }
    }
}
