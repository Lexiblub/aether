import QtQuick
import qs.config
import qs.modules.media
import qs.widgets

StyledRect {
    implicitHeight: view.implicitHeight + Appearance.padding.normal * 2
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerHigh)

    PlayerView {
        id: view
        anchors.fill: parent
        anchors.margins: Appearance.padding.normal
    }
}
