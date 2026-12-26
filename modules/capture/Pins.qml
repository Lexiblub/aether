import Quickshell
import QtQuick
import qs.config
import qs.services
import qs.utils
import qs.widgets

/**
 * Pictures that stay on top, on every workspace. They are ordinary windows with a rule
 * in hypr/aether-rules.lua, so Hyprland moves them, and they cost nothing.
 */
Variants {
    model: Capture.pins

    FloatingWindow {
        id: win

        required property var modelData
        readonly property real ratio: still.sourceSize.width > 0 ? still.sourceSize.height / still.sourceSize.width : 1

        title: `Pinned picture ${modelData.id}`
        color: "transparent"
        implicitWidth: modelData.width || Math.min(480, still.sourceSize.width || 480)
        implicitHeight: implicitWidth * ratio
        onClosed: Capture.unpin(modelData.id)

        onBackingWindowVisibleChanged: {
            if (backingWindowVisible && modelData.x >= 0)
                place.start();
        }

        Timer {
            // As soon as Hyprland knows the window: where the picture was taken
            id: place
            interval: 60
            property int tries: 0
            onTriggered: Windows.refresh(() => {
                const me = Windows.clients.find(w => w.title === win.title);
                if (me)
                    Windows.act(me.address, "move", { x: Math.round(win.modelData.x + (Windows.screen?.x ?? 0)), y: Math.round(win.modelData.y + (Windows.screen?.y ?? 0)) });
                else if (tries++ < 10)
                    restart();
            })
        }

        Image {
            id: still
            anchors.fill: parent
            source: Paths.url(win.modelData.file)
            cache: false
            smooth: width !== sourceSize.width
        }
        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: 1
            border.color: Theme.primary
        }

        function choose(): void {
            menu.open(spot, [
                { name: "Copy", symbol: "content_copy", run: () => Quickshell.execDetached(["sh", "-c", 'wl-copy < "$1"', "sh", win.modelData.file]) },
                { name: "Edit", symbol: "edit", run: () => Capture.editing = win.modelData.file },
                { name: "See-through", symbol: "opacity", checked: still.opacity < 1, run: () => still.opacity = still.opacity < 1 ? 1 : 0.55 },
                { name: "Close", symbol: "close", danger: true, run: () => Capture.unpin(win.modelData.id) }
            ]);
        }

        HoverHandler {
            id: over
        }
        TapHandler {
            onDoubleTapped: Capture.unpin(win.modelData.id)
        }
        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: win.choose()
        }
        TapHandler {
            acceptedDevices: PointerDevice.TouchScreen
            onLongPressed: win.choose()
        }
        DragHandler {
            target: null
            onActiveChanged: {
                if (active)
                    win.startSystemMove();
            }
        }
        WheelHandler {
            onWheel: event => {
                const by = event.angleDelta.y > 0 ? 1.1 : 0.9;
                const width = Math.max(60, Math.round(win.width * by));
                Hypr.dispatch(`hl.dsp.window.resize({ x = ${width}, y = ${Math.round(width * win.ratio)}, window = ${Hypr.lua(`title:^${win.title}$`)} })`);
            }
        }

        Item {
            id: spot
            anchors.centerIn: parent
        }
        ContextMenu {
            id: menu
        }

        IconButton {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 4
            visible: over.hovered
            color: Theme.surfaceContainer
            icon: "close"
            iconSize: Appearance.font.normal
            onClicked: Capture.unpin(win.modelData.id)
        }
    }
}
