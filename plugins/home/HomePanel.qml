import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Panel {
    id: win
    required property var main

    // What the search leaves, room by room. Values come last
    readonly property var found: {
        const words = field.typed.toLowerCase().split(/\s+/).filter(w => w);
        return main.things.filter(t => words.every(w => `${t.name} ${t.room}`.toLowerCase().includes(w)));
    }
    readonly property var scenes: found.filter(t => t.kind === "scene" || t.kind === "script")
    readonly property var rows: {
        const order = ["light", "switch", "input_boolean", "fan", "cover", "climate", "lock", "media_player", "vacuum", "sensor"];
        const list = found.filter(t => order.includes(t.kind)).sort((a, b) => (a.room || "~").localeCompare(b.room || "~") || order.indexOf(a.kind) - order.indexOf(b.kind) || a.name.localeCompare(b.name));
        return list.reduce((all, t, i) => [...all, ...(i === 0 || list[i - 1].room !== t.room ? [{ head: t.room || "Elsewhere" }] : []), t], []);
    }

    name: "home"
    implicitWidth: 460

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        StyledTextField {
            id: field
            Layout.fillWidth: true
            focus: true
            visible: win.main.things.length > 0
            placeholderText: "Find a lamp or a room"
            onTypedChanged: view.positionViewAtBeginning()
            onAccepted: {
                catchUp();
                const first = [...win.scenes, ...win.rows].find(t => t.id);
                if (first && text)
                    win.main.use(first.id);
            }
        }
        Flow {
            Layout.fillWidth: true
            visible: win.scenes.length > 0
            spacing: Appearance.padding.small
            Repeater {
                model: win.scenes.length
                TextButton {
                    required property int index
                    readonly property var thing: win.scenes[index] ?? ({ kind: "scene", name: "" })
                    icon: win.main.symbol(thing)
                    text: thing.name
                    onClicked: win.main.use(thing.id)
                }
            }
        }
        ListView {
            id: view
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 520)
            visible: count > 0
            clip: true
            spacing: 2
            model: Rows {
                of: win.rows
            }

            delegate: Item {
                id: row
                required property int index
                readonly property var thing: win.rows[index] ?? ({ head: "" })
                readonly property bool head: thing.head !== undefined
                readonly property bool on: !head && win.main.isOn(thing)
                readonly property bool gone: !head && (thing.state === "unavailable" || thing.state === "unknown")
                readonly property bool favorite: win.main.favorites.some(f => f.id === thing.id)

                width: view.width
                implicitHeight: head ? 34 : 50

                StyledText {
                    visible: row.head
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 4
                    text: row.thing.head ?? ""
                    font.weight: 600
                    color: Theme.primary
                }
                StateLayer {
                    visible: !row.head
                    radius: Appearance.rounding.small
                    buttons: Qt.LeftButton | Qt.RightButton
                    onClicked: if (!row.gone)
                        win.main.use(row.thing.id)
                    onRightClicked: menu.open(row, [
                        { name: row.favorite ? "No longer a favorite" : "A favorite: for the control center and for keys", symbol: "star", run: () => win.main.favor(row.thing, !row.favorite) },
                        { name: "Copy its name in Home Assistant", symbol: "content_copy", run: () => Apps.copy(row.thing.id) }
                    ])
                }
                RowLayout {
                    visible: !row.head
                    opacity: row.gone ? 0.5 : 1
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.rightMargin: Appearance.padding.small
                    spacing: Appearance.padding.normal

                    MaterialIcon {
                        text: row.head ? "" : win.main.symbol(row.thing)
                        color: row.on ? Theme.primary : Theme.outline
                        fill: row.on ? 1 : 0
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        StyledText {
                            Layout.fillWidth: true
                            text: row.thing.name ?? ""
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: !row.head && row.thing.kind !== "sensor"
                            text: row.head ? "" : win.main.about(row.thing)
                            elide: Text.ElideRight
                            font.pixelSize: Appearance.font.small
                            color: Theme.overSurfaceVariant
                        }
                    }
                    MaterialIcon {
                        visible: row.favorite
                        text: "star"
                        fill: 1
                        color: Theme.tertiary
                        font.pixelSize: Appearance.font.normal
                    }
                    StyledText {
                        visible: row.thing.kind === "sensor"
                        text: visible ? win.main.about(row.thing) : ""
                    }
                    StyledSlider {
                        visible: row.thing.kind === "light" && row.on && row.thing.light >= 0
                        Layout.preferredWidth: 120
                        implicitHeight: 24
                        value: Math.max(0, row.thing.light ?? 0)
                        onPressedChanged: if (!pressed)
                            win.main.dim(row.thing, value)
                    }
                    Row {
                        visible: row.thing.kind === "climate" && row.on
                        IconButton {
                            icon: "remove"
                            onClicked: win.main.warm(row.thing, -0.5)
                        }
                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: `${row.thing.wanted ?? "–"}°`
                        }
                        IconButton {
                            icon: "add"
                            onClicked: win.main.warm(row.thing, 0.5)
                        }
                    }
                    Row {
                        visible: row.thing.kind === "cover" && !row.gone
                        Repeater {
                            model: [["keyboard_arrow_up", "open_cover"], ["stop", "stop_cover"], ["keyboard_arrow_down", "close_cover"]]
                            IconButton {
                                required property var modelData
                                icon: modelData[0]
                                onClicked: win.main.call(`cover/${modelData[1]}`, { entity_id: row.thing.id })
                            }
                        }
                    }
                    StyledSwitch {
                        visible: ["light", "switch", "input_boolean", "fan", "climate", "vacuum"].includes(row.thing.kind) && !row.gone
                        on: row.on
                        onClicked: win.main.use(row.thing.id)
                    }
                    IconButton {
                        visible: (row.thing.kind === "media_player" || row.thing.kind === "lock") && !row.gone
                        icon: row.thing.kind === "lock" ? row.on ? "lock" : "lock_open" : row.on ? "pause" : "play_arrow"
                        onClicked: win.main.use(row.thing.id)
                    }
                }
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            wrapMode: Text.Wrap
            text: !win.main.address ? "Where is your Home Assistant?" : win.main.problem || (win.main.things.length ? field.text && !win.found.length ? "Nothing is called like that" : "" : "One moment…")
            color: win.main.problem ? Theme.error : Theme.overSurfaceVariant
        }
        TextButton {
            visible: !win.main.address || win.main.problem !== ""
            icon: "settings"
            text: "Set it up"
            onClicked: Plugins.settings("home")
        }
    }

    ContextMenu {
        id: menu
    }
}
