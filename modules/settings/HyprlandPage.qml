import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/**
 * Every option that Hyprland has. It describes them itself, so this page always fits the
 * version that is installed.
 */
ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    property var all: []      // { name, description, default, current, min, max, map, path }
    readonly property var shown: {
        const words = finder.typed.toLowerCase().split(/\s+/).filter(w => w);
        const list = changed.checked ? all.filter(o => HyprConf.isSet(o.path)) : all;
        return words.length ? list.filter(o => words.every(w => `${o.name} ${o.description}`.toLowerCase().includes(w))) : list;
    }

    Component.onCompleted: Hypr.json("descriptions", list => {
        all = list.map(o => Object.assign(o, { path: o.name.replace(/:/g, ".").replace(/-/g, "_") }));
    })

    StyledText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: `${all.length} options, straight from Hyprland. What you change here counts more than your hyprland.lua, and the arrow brings your own value back.`
        color: Theme.overSurfaceVariant
        font.pixelSize: Appearance.font.small
    }
    StyledTextField {
        id: finder
        Layout.fillWidth: true
        placeholderText: "Search, such as border or touchpad"
        Component.onCompleted: forceActiveFocus()
        onTypedChanged: view.positionViewAtBeginning()
    }
    OptionToggle {
        id: changed
        label: "Only those that I changed here"
        onToggled: v => {
            checked = v;
            view.positionViewAtBeginning();
        }
    }

    ListView {
        id: view
        Layout.fillWidth: true
        // As long as the window, and it scrolls by itself: 400 rows at once would be slow
        implicitHeight: Math.max(300, (page.Window.window?.height ?? 700) - 330)
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        model: Rows {
            of: page.shown
        }

        delegate: StyledRect {
            id: row

            required property int index
            readonly property var option: page.shown[index] ?? ({ name: "", description: "", path: "" })
            readonly property var value: HyprConf.current[option.path] ?? option.current
            readonly property string kind: option.map ? "map" : typeof option.default === "boolean" ? "bool" : "text"
            readonly property bool number: typeof option.default === "number"

            width: view.width - Appearance.padding.normal
            height: line.implicitHeight + Appearance.padding.normal * 2
            radius: Appearance.rounding.small
            color: Theme.surfaceContainer

            RowLayout {
                id: line
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Appearance.padding.large
                anchors.rightMargin: Appearance.padding.large
                spacing: Appearance.padding.normal

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: row.option.name
                        font.family: Appearance.font.mono
                        font.pixelSize: Appearance.font.small
                        color: HyprConf.isSet(row.option.path) ? Theme.primary : Theme.overSurface
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: row.option.description + (row.number && row.option.max !== null && row.option.max !== undefined ? `  (${row.option.min} to ${row.option.max})` : "")
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                }

                StyledSwitch {
                    visible: row.kind === "bool"
                    on: !!row.value
                    onClicked: HyprConf.set(row.option.path, checked)
                }
                TextButton {
                    id: chooser
                    visible: row.kind === "map"
                    readonly property var entries: (row.option.map ?? []).map(m => ({ name: Object.keys(m)[0].replace(/_/g, " "), value: Object.values(m)[0] })).sort((a, b) => a.value - b.value)
                    text: entries.find(e => e.value === row.value)?.name ?? `${row.value}`
                    icon: "arrow_drop_down"
                    onClicked: menu.open(chooser, entries.map(e => ({ name: e.name, checked: e.value === row.value, run: () => HyprConf.set(row.option.path, e.value) })))
                }
                StyledTextField {
                    visible: row.kind === "text"
                    Layout.preferredWidth: row.number ? 90 : 220
                    text: row.value === "[[EMPTY]]" || row.value === undefined || row.value === null ? "" : Array.isArray(row.value) ? row.value.join(" ") : `${row.value}`
                    font.pixelSize: Appearance.font.small
                    onEditingFinished: {
                        const old = Array.isArray(row.value) ? row.value.join(" ") : `${row.value}`;
                        if (text === old || text === "" && old === "[[EMPTY]]")
                            return;
                        const n = parseFloat(text);
                        if (!row.number)
                            HyprConf.set(row.option.path, text);
                        else if (!isNaN(n))
                            HyprConf.set(row.option.path, Math.max(row.option.min ?? n, Math.min(row.option.max ?? n, n)));
                    }
                }
                HyprReset {
                    path: row.option.path
                }
            }
        }
    }

    ContextMenu {
        id: menu
    }
}
