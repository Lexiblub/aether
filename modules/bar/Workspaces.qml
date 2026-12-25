import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** The workspaces: dots, numbers, or the icons of the apps on them. */
BarItem {
    id: root

    readonly property string style: Config.bar.workspaceStyle
    // With workspaces of its own for each screen, only those of this one
    readonly property var monitor: Config.windows.ownWorkspaces ? Hyprland.monitorFor(root.QsWindow.window?.screen ?? null) : null
    readonly property int before: Windows.before(monitor)
    readonly property int activeId: (monitor ? monitor.activeWorkspace : Hyprland.focusedWorkspace)?.id ?? before + 1

    // The first few always, the others while they are in use
    readonly property var ids: {
        const list = [];
        for (let i = 1; i <= Config.bar.workspaceCount; i++)
            list.push(before + i);
        for (const w of Hyprland.workspaces.values) {
            if (w.id > 0 && !list.includes(w.id) && (!monitor || w.monitor === monitor))
                list.push(w.id);
        }
        if (activeId > 0 && !list.includes(activeId))
            list.push(activeId);
        return list.sort((a, b) => a - b);
    }

    function go(id: int): void {
        Hypr.dispatch(`hl.dsp.focus({ workspace = ${id} })`);
    }

    onScrolled: by => {
        const next = ids[ids.indexOf(activeId) - by];
        if (next)
            go(next);
    }

    GridLayout {
        columns: root.vertical ? 1 : -1
        rows: root.vertical ? -1 : 1
        columnSpacing: root.style === "dots" ? Appearance.padding.small : 3
        rowSpacing: columnSpacing

        Repeater {
            model: ScriptModel {
                values: root.ids
            }

            Item {
                id: spot

                required property int modelData
                readonly property var workspace: Hyprland.workspaces.values.find(w => w.id === modelData) ?? null
                readonly property bool active: root.activeId === modelData
                readonly property bool urgent: workspace?.urgent ?? false
                readonly property bool dots: root.style === "dots"
                readonly property var apps: root.style !== "icons" ? [] : (workspace?.toplevels.values ?? [])
                    .map(t => t.wayland?.appId ?? "").filter((a, i, all) => a && all.indexOf(a) === i).slice(0, 3)
                readonly property color tint: urgent ? Theme.error : active ? Theme.primary : workspace ? Theme.overSurfaceVariant : Theme.outlineVariant

                Layout.alignment: Qt.AlignCenter
                implicitWidth: dots ? pill.width : box.width
                implicitHeight: dots ? pill.height : box.height

                StyledRect {
                    id: pill
                    visible: spot.dots
                    width: !root.vertical && spot.active ? 28 : 10
                    height: root.vertical && spot.active ? 28 : 10
                    radius: Appearance.rounding.full
                    color: spot.tint

                    Behavior on width {
                        Anim { duration: Appearance.anim.fast }
                    }
                    Behavior on height {
                        Anim { duration: Appearance.anim.fast }
                    }
                }

                StyledRect {
                    id: box
                    visible: !spot.dots
                    width: root.vertical ? 30 : Math.max(26, inside.implicitWidth + 10)
                    height: root.vertical ? Math.max(26, inside.implicitHeight + 8) : 26
                    radius: Appearance.rounding.small
                    color: spot.active ? Theme.primaryContainer : spot.workspace && !spot.apps.length ? Theme.alpha(Theme.surfaceContainerHighest, 0.6) : "transparent"

                    GridLayout {
                        id: inside
                        anchors.centerIn: parent
                        columns: root.vertical ? 1 : -1
                        rows: root.vertical ? -1 : 1
                        columnSpacing: 3
                        rowSpacing: 3

                        StyledText {
                            Layout.alignment: Qt.AlignCenter
                            visible: spot.apps.length === 0
                            text: Windows.numberOf(spot.modelData)
                            font.pixelSize: Appearance.font.small
                            font.weight: spot.active ? 700 : 500
                            color: spot.active ? Theme.overPrimaryContainer : spot.tint
                        }
                        Repeater {
                            model: spot.apps

                            AppIcon {
                                required property string modelData
                                Layout.alignment: Qt.AlignCenter
                                name: Windows.icon(modelData)
                                size: Appearance.font.large + 1
                                opacity: spot.active ? 1 : 0.7
                            }
                        }
                    }
                }

                PressArea {
                    anchors.fill: parent
                    anchors.margins: -3
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onUsed: button => button === Qt.RightButton ? Visibilities.toggle("overview", "") : root.go(spot.modelData)
                }
            }
        }
    }
}
