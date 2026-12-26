import QtQuick
import qs.config

Text {
    // Window titles, Wi-Fi names, songs... can contain anything. By default, Text
    // would treat <b> as formatting, and load the picture of an <img> from the web.
    textFormat: Text.PlainText
    color: Theme.overSurface
    linkColor: Theme.primary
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
