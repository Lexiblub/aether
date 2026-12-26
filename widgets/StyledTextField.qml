import QtQuick
import QtQuick.Controls
import qs.config
import qs.services

TextField {
    id: root

    // For a search: what was typed, but only when no more letters wait. A slow laptop then searches once for all
    // of them, not once for each. Call catchUp() before you use what was found, or it can still be the old list
    property string typed: ""

    function catchUp(): void {
        typed = text;
    }

    onTextChanged: Qt.callLater(catchUp)

    color: Theme.overSurface
    placeholderTextColor: Theme.overSurfaceVariant
    font.family: Appearance.font.family
    font.pixelSize: Appearance.font.normal
    leftPadding: Appearance.padding.large
    rightPadding: Appearance.padding.large
    topPadding: Appearance.padding.normal
    bottomPadding: Appearance.padding.normal

    onActiveFocusChanged: ScreenKeyboard.follow(activeFocus)

    background: Rectangle {
        radius: Appearance.rounding.normal
        color: Theme.raised(Theme.surfaceContainerHigh)
        border.width: root.activeFocus ? 2 : 0
        border.color: Theme.primary

        Behavior on border.width {
            NumberAnimation { duration: Appearance.anim.fast }
        }
    }
}
