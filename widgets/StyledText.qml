import QtQuick
import qs.config

Text {
    color: Theme.onSurface
    font.family: Appearance.font.family
    font.pixelSize: Appearance.font.normal
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter

    Behavior on color {
        ColorAnimation {
            duration: Appearance.anim.fast
        }
    }
}
