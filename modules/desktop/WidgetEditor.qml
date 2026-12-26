import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Move them, make them larger with the wheel, add some, take some away. */
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win
        required property var modelData

        screen: modelData
        color: Theme.alpha("#000000", 0.35)
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aether-draw"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        anchors { left: true; right: true; top: true; bottom: true }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Widgets.arranging = false

            TapHandler {
                onTapped: menu.close()
            }

            Repeater {
                model: Config.desktop.widgets.length

                Item {
                    id: thing
                    required property int index
                    readonly property var entry: Config.desktop.widgets[index] ?? ({})

                    visible: !entry.screen || entry.screen === win.modelData.name
                    width: widget.implicitWidth
                    height: widget.implicitHeight
                    z: mouse.containsMouse ? 1 : 0
                    x: (entry.x ?? 0) * (win.width - width)
                    y: (entry.y ?? 0) * (win.height - height)

                    Widget {
                        id: widget
                        entry: thing.entry
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        radius: Appearance.rounding.normal
                        border.width: 2
                        border.color: Theme.alpha(Theme.primary, mouse.containsMouse ? 1 : 0.5)
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.SizeAllCursor
                        drag.target: thing
                        drag.minimumX: 0
                        drag.minimumY: 0
                        drag.maximumX: win.width - thing.width
                        drag.maximumY: win.height - thing.height
                        onReleased: {
                            if (!drag.active)
                                return;
                            // Near the middle, it goes to the middle
                            const near = v => Math.abs(v - 0.5) < 0.012 ? 0.5 : Math.round(v * 1000) / 1000;
                            Widgets.change(thing.index, { x: near(thing.x / Math.max(1, win.width - thing.width)), y: near(thing.y / Math.max(1, win.height - thing.height)) });
                        }
                        onClicked: event => {
                            if (event.button === Qt.RightButton)
                                menu.open(more, thing.choices());
                        }
                        onWheel: event => Widgets.change(thing.index, { size: Math.max(0.5, Math.min(4, Math.round((thing.entry.size ?? 1) * (event.angleDelta.y > 0 ? 1.08 : 0.925) * 100) / 100)) })
                    }
                    IconButton {
                        id: more
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: -10
                        icon: "more_horiz"
                        active: true
                        iconSize: Appearance.font.large
                        onClicked: menu.open(more, thing.choices())
                    }

                    function choices(): var {
                        const kind = Widgets.type(entry.type);
                        const styles = Object.keys(kind?.styles ?? {}).map(s => ({ name: kind.styles[s], checked: (entry.style ?? "") === s, run: () => Widgets.change(index, { style: s }) }));
                        return [
                            ...styles,
                            { name: "On a card", symbol: "crop_square", checked: !!entry.card, line: styles.length > 0, run: () => Widgets.change(index, { card: !entry.card }) },
                            { name: "Only on this screen", symbol: "monitor", checked: !!entry.screen, run: () => Widgets.change(index, { screen: entry.screen ? "" : win.modelData.name }) },
                            ...(kind?.ask ? [{ name: `${kind.ask.label}…`, symbol: "edit", run: () => { ask.index = index; ask.open(); } }] : []),
                            { name: "Remove", symbol: "delete", danger: true, line: true, run: () => Widgets.remove(index) }
                        ];
                    }
                }
            }
        }

        ContextMenu {
            id: menu
        }

        // ----- what a widget needs to know -----
        StyledRect {
            id: ask
            property int index: -1
            readonly property var entry: Config.desktop.widgets[index] ?? ({})
            readonly property var question: Widgets.type(entry.type ?? "")?.ask ?? ({ key: "", label: "" })

            function open(): void {
                visible = true;
                field.text = entry[question.key] ?? "";
                field.forceActiveFocus();
            }

            visible: false
            anchors.centerIn: parent
            width: 460
            height: 120
            color: Theme.surface
            radius: Appearance.rounding.large
            border.width: 1
            border.color: Theme.outlineVariant

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Appearance.padding.large
                StyledText {
                    text: ask.question.label
                    font.weight: 600
                }
                RowLayout {
                    StyledTextField {
                        id: field
                        Layout.fillWidth: true
                        placeholderText: ask.question.hint ?? (ask.question.key === "path" ? "~/Pictures/family.jpg" : "date +%V")
                        onAccepted: {
                            Widgets.change(ask.index, { [ask.question.key]: text });
                            ask.visible = false;
                        }
                        Keys.onEscapePressed: ask.visible = false
                    }
                    IconButton {
                        visible: ask.question.key === "path"
                        icon: "folder_open"
                        onClicked: picker.choose("Picture", ["Pictures (*.jpg *.jpeg *.png *.webp *.avif)"], file => field.text = file)
                    }
                }
            }
            FilePicker {
                id: picker
            }
        }

        // ----- the bar at the bottom -----
        StyledRect {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Appearance.padding.larger
            width: row.implicitWidth + Appearance.padding.large * 2
            height: row.implicitHeight + Appearance.padding.normal * 2
            radius: Appearance.rounding.full
            color: Theme.surface

            RowLayout {
                id: row
                anchors.centerIn: parent
                spacing: Appearance.padding.normal

                StyledText {
                    text: "Drag to move, turn the wheel for the size"
                    color: Theme.overSurfaceVariant
                }
                TextButton {
                    id: adder
                    icon: "add"
                    text: "Add"
                    onClicked: menu.open(adder, Widgets.usable.map(t => ({ name: t.name, symbol: t.icon, run: () => Widgets.add(t.id, "") })))
                }
                TextButton {
                    kind: "filled"
                    text: "Done"
                    onClicked: Widgets.arranging = false
                }
            }
        }
    }
}
