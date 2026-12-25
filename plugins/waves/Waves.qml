import QtQuick
import qs.config
import qs.services

/** The bars. 'count' of them, taken from the 32 that there are. */
Item {
    id: root

    property int count: 32
    property real gap: 3
    property color color: Theme.primary
    readonly property var main: Plugins.mains.waves
    property bool watching: visible

    visible: main?.on ?? Players.isPlaying
    Component.onCompleted: watch(watching)
    Component.onDestruction: watch(false)
    onWatchingChanged: watch(watching)

    property bool counted: false
    function watch(on: bool): void {
        if (on === counted || !main)
            return;
        counted = on;
        main.watchers += on ? 1 : -1;
    }

    Repeater {
        model: root.count

        Rectangle {
            required property int index
            readonly property real level: root.main?.levels[Math.floor(index * 32 / root.count)] ?? 0

            x: index * (width + root.gap)
            anchors.bottom: parent.bottom
            width: (root.width - (root.count - 1) * root.gap) / root.count
            height: Math.max(width, root.height * Math.min(1, level))
            radius: width / 2
            color: root.color
        }
    }
}
