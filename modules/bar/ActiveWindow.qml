import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

RowLayout {
    id: root

    property bool vertical: true
    readonly property var toplevel: ToplevelManager.activeToplevel
    readonly property var entry: toplevel?.appId ? DesktopEntries.heuristicLookup(toplevel.appId) : null

    spacing: Appearance.padding.small
    visible: toplevel !== null

    IconImage {
        Layout.alignment: Qt.AlignCenter
        implicitSize: Appearance.font.larger
        source: Quickshell.iconPath(root.entry?.icon, "application-x-executable")
    }

    StyledText {
        visible: !root.vertical
        Layout.fillWidth: true
        text: root.toplevel?.title ?? ""
        color: Theme.onSurfaceVariant
    }
}
