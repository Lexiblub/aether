import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

/**
 * A menu that opens next to something: menu.open(item, entries).
 *
 * An entry has a name, and may have:
 *   symbol, app   a Material symbol or the icon of an app
 *   run           what it does
 *   entries       more entries, which take the place of these
 *   checked       shows a check mark
 *   danger        shown in red
 *   line          a line above it
 */
Scope {
    id: root

    property Item item: null
    property var entries: []
    property var levels: []         // the lists above this one
    property int side: Edges.Top    // where it opens, seen from the item
    readonly property bool opened: item !== null

    signal closed()

    // In Hyprland only one can catch the clicks elsewhere. The panel below does it again when this menu
    // is really gone. Earlier, the menu itself would count as elsewhere
    onOpenedChanged: {
        if (opened) {
            gone.stop();
            Visibilities.menuOpen = true;
        } else {
            gone.restart();
        }
    }
    Component.onDestruction: {
        if (opened || gone.running)
            Visibilities.menuOpen = false;
    }
    Timer {
        id: gone
        interval: 120
        onTriggered: Visibilities.menuOpen = false
    }

    function open(at: Item, list): void {
        if (item) {
            // A window that is already open cannot move to another place. This one goes first
            item = null;
            Qt.callLater(() => root.open(at, list));
            return;
        }
        levels = [];
        entries = list;
        item = at;
    }

    function close(): void {
        if (!item)
            return;
        item = null;
        closed();
    }

    LazyLoader {
        active: root.opened

        PopupWindow {
            id: popup

            anchor.item: root.item
            anchor.edges: root.side
            anchor.gravity: root.side
            anchor.adjustment: PopupAdjustment.All
            anchor.margins { left: -6; right: -6; top: -6; bottom: -6 }
            grabFocus: true
            visible: true
            color: "transparent"
            implicitWidth: Math.max(220, column.implicitWidth + Appearance.padding.small * 2)
            implicitHeight: Math.min(460, column.implicitHeight + Appearance.padding.small * 2)
            onVisibleChanged: {
                if (!visible)
                    root.close();
            }

            StyledRect {
                anchors.fill: parent
                color: Theme.surfaceContainerHigh
                border.width: 1
                border.color: Theme.outlineVariant

                Flickable {
                    // Long lists scroll
                    anchors.fill: parent
                    anchors.margins: Appearance.padding.small
                    contentHeight: column.implicitHeight
                    clip: true

                    ColumnLayout {
                        id: column
                        width: parent.width
                        spacing: 0

                        MenuRow {
                            visible: root.levels.length > 0
                            symbol: "arrow_back"
                            name: "Back"
                            onChosen: {
                                root.entries = root.levels[root.levels.length - 1];
                                root.levels = root.levels.slice(0, -1);
                            }
                        }

                        Repeater {
                            model: root.entries

                            ColumnLayout {
                                id: row
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 0

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.margins: 4
                                    visible: row.modelData.line ?? false
                                    implicitHeight: 1
                                    color: Theme.outlineVariant
                                }

                                MenuRow {
                                    name: row.modelData.name
                                    symbol: row.modelData.symbol ?? ""
                                    app: row.modelData.app ?? ""
                                    checked: row.modelData.checked ?? false
                                    danger: row.modelData.danger ?? false
                                    more: !!row.modelData.entries
                                    onChosen: {
                                        if (more) {
                                            root.levels = [...root.levels, root.entries];
                                            root.entries = row.modelData.entries;
                                            return;
                                        }
                                        const run = row.modelData.run;
                                        root.close();
                                        if (run)
                                            run();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component MenuRow: Rectangle {
        id: entry

        property alias name: label.text
        property alias symbol: symbol.text
        property alias app: icon.name
        property bool checked: false
        property bool danger: false
        property bool more: false

        signal chosen()

        Layout.fillWidth: true
        implicitWidth: line.implicitWidth + Appearance.padding.normal * 2
        implicitHeight: 34
        radius: Appearance.rounding.small
        color: "transparent"

        RowLayout {
            id: line
            anchors.fill: parent
            anchors.leftMargin: Appearance.padding.normal
            anchors.rightMargin: Appearance.padding.normal
            spacing: Appearance.padding.normal

            MaterialIcon {
                id: symbol
                visible: text !== ""
                font.pixelSize: Appearance.font.large
                color: entry.danger ? Theme.error : Theme.overSurfaceVariant
            }
            AppIcon {
                id: icon
                visible: name !== ""
                size: Appearance.font.large
            }
            StyledText {
                id: label
                Layout.fillWidth: true
                Layout.maximumWidth: 320
                color: entry.danger ? Theme.error : Theme.overSurface
            }
            MaterialIcon {
                visible: entry.checked || entry.more
                text: entry.more ? "chevron_right" : "check"
                font.pixelSize: Appearance.font.large
                color: Theme.primary
            }
        }

        StateLayer {
            onClicked: entry.chosen()
        }
    }
}
