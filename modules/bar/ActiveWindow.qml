import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** The window in use. */
BarItem {
    id: root

    readonly property var toplevel: ToplevelManager.activeToplevel

    shown: !!toplevel
    hint: toplevel?.title ?? ""

    RowLayout {
        width: root.vertical ? implicitWidth : Math.min(implicitWidth, 340)
        spacing: Appearance.padding.small

        AppIcon {
            Layout.margins: 4
            name: Windows.icon(root.toplevel?.appId ?? "")
        }
        StyledText {
            visible: !root.vertical
            Layout.fillWidth: true
            text: root.toplevel?.title ?? ""
            color: Theme.overSurfaceVariant
        }
    }

    MouseArea {
        width: root.implicitWidth
        height: root.implicitHeight
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.MiddleButton)
                Windows.close(Windows.active());
            else
                Visibilities.toggle(event.button === Qt.RightButton ? "launcher" : "overview", event.button === Qt.RightButton ? "%" : "");
        }
    }
}
