import QtQuick
import qs.widgets

/** Things that fall or float. One clock moves all of them, 25 times a second. */
Item {
    id: root

    property string kind: "snow"
    property int count: 60
    property bool running: true

    readonly property bool rain: kind === "rain"
    readonly property bool leaves: kind === "leaves"
    readonly property bool petals: kind === "petals"
    readonly property bool flies: kind === "fireflies"
    property real time: 1000        // seconds, so that the first ones are already on their way

    Timer {
        running: root.running
        interval: 40
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.time += 0.04;
            for (let i = 0; i < things.count; i++)
                root.move(things.itemAt(i), root.time);
        }
    }

    // The same number gives the same thing, so nothing has to be remembered
    function chance(n: real): real {
        const x = Math.sin(n * 127.1 + 311.7) * 43758.5453;
        return x - Math.floor(x);
    }

    // One loop for all is much lighter than a binding for each
    function move(one, t: real): void {
        if (!one)
            return;
        const a = one.a, b = one.b, c = one.c;
        if (flies) {
            one.x = width * (0.05 + 0.9 * a) + Math.sin(t * (0.2 + 0.2 * b) + c * 6) * 90 + Math.sin(t * 0.7 + a * 9) * 24;
            one.y = height * (0.35 + 0.6 * b) + Math.cos(t * (0.25 + 0.2 * c) + a * 6) * 60;
            one.opacity = Math.max(0, Math.sin(t * (0.7 + b) + c * 6));
            return;
        }
        const leaf = leaves || petals;
        const way = (a * (height + 60) + t * (rain ? 900 + 500 * b : leaf ? 28 + 34 * b : 22 + 40 * b)) % (height + 60);
        one.y = way - 30;
        one.x = (c * width + (rain ? way * 0.12 : Math.sin(t * (0.3 + 0.5 * a) + b * 6) * (leaf ? 46 : 18))) % (width + 40) - 10;
        if (leaf)
            one.rotation = Math.sin(t * (0.6 + b) + c * 6) * 70 + a * 360;
    }

    Repeater {
        id: things
        model: root.flies ? Math.ceil(root.count / 3) : root.rain ? root.count * 2 : root.leaves || root.petals ? Math.ceil(root.count / 2) : root.count

        Item {
            id: one
            required property int index
            readonly property real a: root.chance(index + 1)
            readonly property real b: root.chance(index + 101)
            readonly property real c: root.chance(index + 211)
            rotation: root.rain ? -7 : 0

            Rectangle {
                visible: !root.leaves
                width: root.rain ? 1.4 : root.flies ? 5 : root.petals ? 11 : 2.5 + 4.5 * one.b
                height: root.rain ? 13 + 9 * one.c : root.petals ? 7 : width
                radius: Math.min(width, height) / 2
                topLeftRadius: root.petals ? 0 : radius
                color: root.rain ? "#b9d3ee" : root.flies ? "#ffe98a" : root.petals ? one.c < 0.5 ? "#ffc4d6" : "#ffdbe6" : "white"
                opacity: root.flies ? 1 : root.rain ? 0.35 + 0.25 * one.b : 0.45 + 0.5 * one.b

                Rectangle {
                    // The light around a firefly
                    visible: root.flies
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    radius: 9
                    color: "#ffe98a"
                    opacity: 0.18
                }
            }
            MaterialIcon {
                visible: root.leaves
                text: visible ? "eco" : ""
                fill: 1
                font.pixelSize: 14 + 12 * one.b
                color: ["#d9762b", "#c8503a", "#e0a63a", "#9c5a2c"][Math.floor(one.c * 4)]
                opacity: 0.9
            }
        }
    }
}
