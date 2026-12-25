import Quickshell
import QtQuick
import qs.config

/** Says what something is while the pointer rests on it. Put it into the item. */
Item {
    id: root

    property string text: ""
    property int side: ({ left: Edges.Right, right: Edges.Left, top: Edges.Bottom })[Config.bar.position] ?? Edges.Top
    property bool shown: false

    HoverHandler {
        id: hover
        parent: root.parent
        onHoveredChanged: {
            if (!hovered)
                root.shown = false;
        }
    }

    Timer {
        interval: 600
        running: hover.hovered && root.text !== "" && !root.shown
        onTriggered: root.shown = true
    }

    LazyLoader {
        active: root.shown && root.text !== ""

        PopupWindow {
            anchor.item: root.parent
            anchor.edges: root.side
            anchor.gravity: root.side
            anchor.adjustment: PopupAdjustment.Slide
            anchor.margins { left: -8; right: -8; top: -8; bottom: -8 }
            visible: true
            color: "transparent"
            mask: Region {}
            implicitWidth: Math.min(360, label.implicitWidth) + Appearance.padding.normal * 2
            implicitHeight: label.implicitHeight + Appearance.padding.small * 2

            StyledRect {
                anchors.fill: parent
                radius: Appearance.rounding.small
                color: Theme.surfaceContainerHighest
                border.width: 1
                border.color: Theme.outlineVariant

                StyledText {
                    id: label
                    anchors.centerIn: parent
                    width: Math.min(360, implicitWidth)
                    text: root.text
                    wrapMode: Text.Wrap
                    font.pixelSize: Appearance.font.small
                }
            }
        }
    }
}
