import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.controlcenter
import qs.services
import qs.widgets

/** What may the others in the call see? A screen, a workspace, one window or a part. */
Panel {
    id: panel

    readonly property var choices: [
        ...[...Quickshell.screens].map(s => ({ kind: "screen", what: `screen:${s.name}`, name: Quickshell.screens.length > 1 ? s.model || s.name : "Whole screen", desc: s.name, screen: s })),
        ...Sharing.windows.map(w => {
            const known = Windows.clients.find(c => c.address === w.address) ?? null;
            return { kind: "window", what: `window:${w.id}`, name: w.title || w.app, desc: Windows.app(w.app)?.name ?? w.app, icon: Windows.icon(w.app), handle: known?.handle ?? null };
        })
    ]
    property int chosen: 0
    readonly property int columns: Math.max(1, Math.floor((area.width + Appearance.padding.normal) / (210 + Appearance.padding.normal)))
    readonly property real cell: (area.width + Appearance.padding.normal) / columns - Appearance.padding.normal

    name: "sharing"
    implicitWidth: Math.min((screen?.width ?? 1200) * 0.9, 740)
    implicitHeight: Math.min(all.implicitHeight + padding * 2, room * 0.85)

    onVisibleChanged: {
        if (visible)
            chosen = 0;
        else
            Sharing.answer("");
    }

    ColumnLayout {
        id: all
        anchors.fill: parent
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.normal

            MaterialIcon {
                text: "present_to_all"
                font.pixelSize: 26
                color: Theme.primary
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    text: "What do you want to share?"
                    font.pixelSize: Appearance.font.large
                    font.weight: 600
                }
                StyledText {
                    Layout.fillWidth: true
                    text: "A program asks to see your screen. Of a single window, others see nothing else."
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                    elide: Text.ElideRight
                }
            }
            IconButton {
                icon: "close"
                onClicked: Sharing.answer("")
            }
        }

        Flickable {
            id: area
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: grid.implicitHeight
            contentHeight: grid.implicitHeight
            clip: true
            focus: true
            boundsBehavior: Flickable.StopAtBounds

            Keys.onPressed: event => {
                const move = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -panel.columns, [Qt.Key_Down]: panel.columns, [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: -1 }[event.key];
                if (move)
                    panel.chosen = Math.max(0, Math.min(panel.choices.length - 1, panel.chosen + move));
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                    Sharing.answer(panel.choices[panel.chosen].what);
                else
                    return;
                event.accepted = true;
            }

            Flow {
                id: grid
                width: area.width
                spacing: Appearance.padding.normal

                Repeater {
                    model: panel.choices

                    StyledRect {
                        id: choice
                        required property var modelData
                        required property int index

                        width: panel.cell
                        height: 168
                        color: index === panel.chosen ? Theme.primaryContainer : Theme.raised(Theme.surfaceContainer)
                        border.width: index === panel.chosen ? 2 : 0
                        border.color: Theme.primary

                        onYChanged: look()
                        Component.onCompleted: look()
                        Connections {
                            target: panel
                            function onChosenChanged(): void { choice.look(); }
                        }
                        function look(): void {
                            if (index === panel.chosen && height > 0)
                                area.contentY = Math.max(0, Math.min(Math.max(0, area.contentHeight - area.height), Math.max(y + height - area.height, Math.min(area.contentY, y))));
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Appearance.padding.small
                            spacing: 4

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                ScreencopyView {
                                    id: view
                                    anchors.centerIn: parent
                                    visible: choice.modelData.kind === "screen"
                                    constraintSize: Qt.size(parent.width, parent.height)
                                    captureSource: visible && panel.visible ? choice.modelData.screen : null
                                }
                                MaterialIcon {
                                    anchors.centerIn: parent
                                    visible: view.visible && !view.hasContent
                                    text: "desktop_windows"
                                    font.pixelSize: 48
                                    color: name.color
                                }
                                WindowPicture {
                                    anchors.fill: parent
                                    visible: choice.modelData.kind === "window"
                                    handle: choice.modelData.handle ?? null
                                    icon: choice.modelData.icon ?? ""
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Appearance.padding.small

                                AppIcon {
                                    visible: choice.modelData.kind === "window"
                                    name: choice.modelData.icon ?? ""
                                    size: 18
                                }
                                MaterialIcon {
                                    visible: choice.modelData.kind === "screen"
                                    text: "desktop_windows"
                                    font.pixelSize: 18
                                    color: name.color
                                }
                                StyledText {
                                    id: name
                                    Layout.fillWidth: true
                                    text: choice.modelData.name
                                    font.pixelSize: Appearance.font.small
                                    elide: Text.ElideRight
                                    color: choice.index === panel.chosen ? Theme.overPrimaryContainer : Theme.overSurface
                                }
                            }
                        }

                        StateLayer {
                            onClicked: Sharing.answer(choice.modelData.what)
                        }
                    }
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            TextButton {
                icon: "crop"
                text: "A part of the screen"
                onClicked: Sharing.choosePart()
            }
            Repeater {
                // Everything on it, wherever you are meanwhile
                model: Sharing.workspaces

                TextButton {
                    required property var modelData
                    icon: "grid_view"
                    text: `Workspace ${modelData.name}`
                    onClicked: Sharing.answer(`workspace-id:${modelData.id}`)
                }
            }
        }

        OptionLine {
            text: "Do not ask again when it wants to see the same"
            checked: Sharing.remember
            onToggled: Sharing.remember = !Sharing.remember
        }
    }
}
