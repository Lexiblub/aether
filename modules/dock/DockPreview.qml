import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** The windows of the app under the pointer, as pictures. */
Scope {
    id: root

    property int side: Edges.Top
    property var group: null        // what is shown
    property Item at: null
    property bool inside: false

    signal chosen(var toplevel)

    function enter(item: Item, next): void {
        leaving.stop();
        if (group) {
            at = item;
            group = next;
            return;
        }
        waiting.item = item;
        waiting.next = next;
        waiting.restart();
    }

    function leave(): void {
        waiting.stop();
        leaving.restart();
    }

    function close(): void {
        waiting.stop();
        group = null;
        inside = false;
    }

    Timer {
        id: waiting
        property Item item
        property var next
        interval: 500
        onTriggered: {
            root.at = item;
            root.group = next;
        }
    }

    Timer {
        id: leaving
        interval: 250
        onTriggered: {
            if (!root.inside)
                root.close();
        }
    }

    LazyLoader {
        active: root.group !== null

        PopupWindow {
            readonly property var windows: root.group?.windows ?? []

            anchor.item: root.at
            anchor.edges: root.side
            anchor.gravity: root.side
            anchor.adjustment: PopupAdjustment.Slide
            anchor.margins { left: -10; right: -10; top: -10; bottom: -10 }
            visible: true
            color: "transparent"
            implicitWidth: row.implicitWidth + Appearance.padding.small * 2
            implicitHeight: row.implicitHeight + Appearance.padding.small * 2

            StyledRect {
                anchors.fill: parent
                color: Theme.surfaceContainerHigh
                border.width: 1
                border.color: Theme.outlineVariant

                HoverHandler {
                    onHoveredChanged: {
                        root.inside = hovered;
                        if (!hovered)
                            root.leave();
                    }
                }

                RowLayout {
                    id: row
                    anchors.centerIn: parent
                    spacing: Appearance.padding.small

                    StyledText {
                        visible: windows.length === 0
                        Layout.margins: 4
                        text: Apps.find(root.group?.id ?? "")?.name ?? root.group?.id ?? ""
                    }

                    Repeater {
                        model: windows.slice(0, 5)

                        StyledRect {
                            id: card

                            required property var modelData

                            implicitWidth: 200
                            implicitHeight: 140
                            radius: Appearance.rounding.small
                            color: modelData.activated ? Theme.secondaryContainer : Theme.surfaceContainer

                            StateLayer {
                                onClicked: {
                                    root.chosen(card.modelData);
                                    root.close();
                                }
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Appearance.padding.small
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: card.modelData.title
                                        font.pixelSize: Appearance.font.small
                                    }
                                    IconButton {
                                        implicitHeight: 22
                                        icon: "close"
                                        iconSize: Appearance.font.normal
                                        onClicked: Windows.close(`0x${card.modelData.address}`)
                                    }
                                }
                                WindowPicture {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    handle: card.modelData
                                    icon: Windows.icon(card.modelData.wayland?.appId ?? "")
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
