import QtQuick
import QtQuick.Effects
import qs.config
import qs.services
import qs.widgets

/** One of the things on the desktop, with the look and size that you chose. */
Item {
    id: root

    property var entry: ({})
    readonly property var kind: Widgets.type(entry.type ?? "")
    readonly property real size: entry.size ?? 1

    implicitWidth: Math.ceil(box.implicitWidth * size)
    implicitHeight: Math.ceil(box.implicitHeight * size)

    StyledRect {
        id: box
        readonly property int gap: root.entry.card ? Appearance.padding.large : 14

        width: implicitWidth
        height: implicitHeight
        implicitWidth: (loader.item?.implicitWidth ?? 0) + gap * 2
        implicitHeight: (loader.item?.implicitHeight ?? 0) + gap * 2
        scale: root.size
        transformOrigin: Item.TopLeft
        radius: Appearance.rounding.large
        color: root.entry.card ? Theme.panel(Theme.surface) : "transparent"

        // Without a card, a soft shadow keeps it readable on every picture. It is only
        // painted again when something in it changes
        layer.enabled: !root.entry.card && root.kind?.shadow !== false
        layer.textureSize: Qt.size(Math.ceil(width * root.size * Screen.devicePixelRatio), Math.ceil(height * root.size * Screen.devicePixelRatio))
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.55
            shadowBlur: 0.7
            shadowVerticalOffset: 1
            autoPaddingEnabled: false
        }

        Loader {
            id: loader
            x: box.gap
            y: box.gap
            source: root.kind?.file ?? ""
            onLoaded: item.entry = Qt.binding(() => root.entry)
        }
    }
}
