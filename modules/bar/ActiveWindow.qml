import Quickshell
import Quickshell.Wayland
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

    AppIcon {
        Layout.alignment: Qt.AlignCenter
        name: root.entry?.icon ?? ""
    }

    StyledText {
        visible: !root.vertical
        Layout.fillWidth: true
        text: root.toplevel?.title ?? ""
        color: Theme.overSurfaceVariant
    }
}
