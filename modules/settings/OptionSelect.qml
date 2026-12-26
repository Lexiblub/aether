import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

/** One of many, from a menu. Entries are as in ContextMenu, with a 'value' instead of 'run'. */
RowLayout {
    id: root
    opacity: enabled ? 1 : 0.4

    property string label: ""
    property string desc: ""
    property var entries: []
    property var current: ""
    property string shown: nameOf(entries) || `${current}` || "Not set"

    signal selected(var value)

    function nameOf(list): string {
        for (const e of list) {
            if (e.value !== undefined && e.value === current)
                return e.name;
            const inside = e.entries ? nameOf(e.entries) : "";
            if (inside)
                return inside;
        }
        return "";
    }

    function menuOf(list): var {
        return list.map(e => Object.assign({}, e, e.entries ? { entries: menuOf(e.entries) } : { checked: e.value === current, run: () => root.selected(e.value) }));
    }

    Layout.fillWidth: true
    spacing: Appearance.padding.normal

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        StyledText {
            Layout.fillWidth: true
            text: root.label
        }
        StyledText {
            Layout.fillWidth: true
            visible: root.desc.length > 0
            text: root.desc
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }
    }

    TextButton {
        id: button
        Layout.maximumWidth: 300
        text: root.shown
        icon: "arrow_drop_down"
        onClicked: menu.opened ? menu.close() : menu.open(button, root.menuOf(root.entries))
    }

    ContextMenu {
        id: menu
        side: Edges.Bottom
    }
}
