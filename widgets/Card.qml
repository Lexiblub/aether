import QtQuick
import qs.config

StyledRect {
    default property alias content: inner.data
    property alias padding: inner.anchors.margins

    color: Theme.raised(Theme.surfaceContainer)
    radius: Appearance.rounding.large
    implicitWidth: inner.childrenRect.width + padding * 2
    implicitHeight: inner.childrenRect.height + padding * 2

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
    }
}
