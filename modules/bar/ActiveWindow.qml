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

    PressArea {
        width: root.implicitWidth
        height: root.implicitHeight
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onUsed: button => {
            if (button === Qt.MiddleButton)
                Windows.close(Windows.active());
            else
                Visibilities.toggle(button === Qt.RightButton ? "launcher" : "overview", button === Qt.RightButton ? "%" : "");
        }
    }
}
