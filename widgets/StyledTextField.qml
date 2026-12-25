import QtQuick
import QtQuick.Controls
import qs.config
import qs.services

TextField {
    id: root

    color: Theme.overSurface
    placeholderTextColor: Theme.overSurfaceVariant
    font.family: Appearance.font.family
    font.pixelSize: Appearance.font.normal
    leftPadding: Appearance.padding.large
    rightPadding: Appearance.padding.large
    topPadding: Appearance.padding.normal
    bottomPadding: Appearance.padding.normal

    onActiveFocusChanged: {
        if (activeFocus && Tablet.on && Config.screenKeyboard.auto)
            ScreenKeyboard.open = true;
    }

    background: Rectangle {
        radius: Appearance.rounding.normal
        color: Theme.surfaceContainerHigh
        border.width: root.activeFocus ? 2 : 0
        border.color: Theme.primary

        Behavior on border.width {
            NumberAnimation { duration: Appearance.anim.fast }
        }
    }
}
