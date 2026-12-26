import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Your favorite apps and the running ones, at an edge of the screen. */
Variants {
    model: Config.dock.enabled ? Quickshell.screens : []

    PanelWindow {
        id: win

        required property var modelData
        readonly property string pos: Config.dock.position
        readonly property bool vertical: pos === "left" || pos === "right"
        readonly property bool covered: (Hyprland.monitorFor(screen)?.activeWorkspace?.toplevels.values.length ?? 0) > 0
        readonly property bool wanted: Config.dock.hide === "never" || hover.hovered || menu.opened || preview.group !== null
            || Config.dock.hide === "windows" && !covered
        property bool shown: true
        readonly property int thickness: Config.dock.iconSize + Appearance.padding.small * 2 + Appearance.padding.small

        onWantedChanged: {
            if (wanted)
                shown = true;
            else
                patience.restart();
        }
        Component.onCompleted: shown = wanted

        screen: modelData
        color: "transparent"
        WlrLayershell.namespace: "aether-dock"
        exclusiveZone: Config.dock.hide === "never" ? thickness : 0
        anchors {
            left: pos === "left"
            right: pos === "right"
            bottom: pos === "bottom"
            top: pos === "top"
        }
        implicitWidth: vertical ? thickness : card.width + Appearance.padding.small * 2
        implicitHeight: vertical ? card.height + Appearance.padding.small * 2 : thickness
        mask: Region {
            item: win.shown ? card : edge
        }

        Timer {
            id: patience
            interval: 350
            onTriggered: win.shown = win.wanted
        }

        // The pinned apps, then the others that are running
        readonly property var groups: {
            const found = {};
            for (const id of Config.apps.pinned)
                found[id] = { id, pinned: true, windows: [] };
            for (const t of Hyprland.toplevels.values) {
                const appId = t.wayland?.appId;
                if (!appId)
                    continue;
                const id = Windows.app(appId)?.id ?? appId;
                (found[id] = found[id] ?? { id, pinned: false, windows: [] }).windows.push(t);
            }
            return found;
        }

        function click(group): void {
            const n = group.windows.length;
            if (!n)
                return Apps.launch(Apps.find(group.id), null);
            const active = group.windows.findIndex(t => t.activated);
            if (active >= 0 && n === 1)
                Windows.minimize(`0x${group.windows[0].address}`);
            else
                focus(group.windows[(active + 1) % n]);
        }

        function focus(t): void {
            const address = `0x${t.address}`;
            if (t.workspace?.name === Windows.hiddenPlace)
                Windows.act(address, "move", { workspace: Windows.here() });
            Hypr.dispatch(`hl.dsp.focus({ window = "address:${address}" })`);
        }

        function entriesFor(group): var {
            const app = Apps.find(group.id);
            const pins = Config.apps.pinned;
            const windows = group.windows;
            return [
                ...(app?.actions ?? []).map(a => ({ name: a.name, app: a.icon || app.icon, run: () => Apps.launch(app, a) })),
                ...(app ? [{ name: windows.length ? "New window" : "Open", symbol: "open_in_new", line: app.actions.length > 0, run: () => Apps.launch(app, null) }] : []),
                ...(app && Apps.fastCard ? [{ name: "Start with the fast graphics", symbol: "speed", run: () => Apps.start(app, null, true) }] : []),
                ...(windows.length > 1 ? [{ name: "Go to a window", symbol: "select_window", entries: windows.map(t => ({ name: t.title, app: app?.icon ?? group.id, run: () => win.focus(t) })) }] : []),
                group.pinned ? { name: "Remove from the dock", symbol: "keep_off", run: () => Config.apps.pinned = pins.filter(p => p !== group.id) }
                    : { name: "Keep in the dock", symbol: "keep", run: () => Config.apps.pinned = [...pins, group.id] },
                { name: "Dock settings", symbol: "settings", run: () => Visibilities.open("settings", "windows/Dock") },
                ...(windows.length ? [{ name: windows.length > 1 ? `Close all ${windows.length} windows` : "Close", symbol: "close", danger: true, line: true, run: () => windows.forEach(t => Windows.close(`0x${t.address}`)) }] : [])
            ];
        }

        HoverHandler {
            id: hover
        }

        ContextMenu {
            id: menu
            side: ({ bottom: Edges.Top, top: Edges.Bottom, left: Edges.Right, right: Edges.Left })[win.pos]
        }

        DockPreview {
            id: preview
            side: menu.side
            onChosen: t => win.focus(t)
        }

        Item {
            // All that is left of a hidden dock: a line that notices the pointer
            id: edge
            width: win.vertical ? 2 : parent.width
            height: win.vertical ? parent.height : 2
            anchors.bottom: win.pos === "bottom" ? parent.bottom : undefined
            anchors.right: win.pos === "right" ? parent.right : undefined
        }

        StyledRect {
            id: card

            readonly property real gone: win.shown ? 0 : win.thickness
            property real away: gone
            Behavior on away {
                Anim {}
            }

            x: win.pos === "left" ? Appearance.padding.small - away : win.pos === "right" ? away : Appearance.padding.small
            y: win.pos === "top" ? Appearance.padding.small - away : win.pos === "bottom" ? away : Appearance.padding.small
            width: list.implicitWidth + Appearance.padding.small * 2
            height: list.implicitHeight + Appearance.padding.small * 2
            visible: away < win.thickness
            color: Theme.panel(Theme.surface)
            radius: Appearance.rounding.large
            border.width: 1
            border.color: Theme.outlineVariant

            GridLayout {
                id: list
                anchors.centerIn: parent
                columns: win.vertical ? 1 : -1
                rows: win.vertical ? -1 : 1
                columnSpacing: 2
                rowSpacing: 2

                IconButton {
                    visible: Config.dock.launcher
                    implicitHeight: Config.dock.iconSize
                    icon: "apps"
                    onClicked: Visibilities.toggle(Tablet.on ? "apps" : "launcher", "")

                    Hint {
                        text: "All apps"
                        side: menu.side
                    }
                }

                Repeater {
                    // Only the names, so that an app keeps its place and its animation
                    model: ScriptModel {
                        values: Object.keys(win.groups)
                    }

                    Item {
                        id: slot

                        required property string modelData
                        readonly property var group: win.groups[modelData] ?? { id: modelData, windows: [], pinned: false }
                        readonly property var app: Apps.find(modelData)
                        readonly property bool active: group.windows.some(t => t.activated)

                        implicitWidth: Config.dock.iconSize
                        implicitHeight: Config.dock.iconSize

                        StyledRect {
                            anchors.fill: parent
                            color: drop.containsDrag ? Theme.secondaryContainer : slot.group.windows.some(t => t.urgent) ? Theme.alpha(Theme.error, 0.3)
                                : slot.active ? Theme.alpha(Theme.primary, 0.18) : mouse.containsMouse ? Theme.alpha(Theme.overSurface, 0.08) : "transparent"
                        }

                        Item {
                            id: face

                            readonly property string appId: slot.modelData

                            width: parent.width
                            height: parent.height
                            Drag.active: mouse.drag.active
                            Drag.source: face
                            Drag.hotSpot.x: width / 2
                            Drag.hotSpot.y: height / 2

                            AppIcon {
                                anchors.centerIn: parent
                                name: slot.app?.icon ?? slot.modelData
                                size: Math.round(Config.dock.iconSize * 0.74)
                                scale: mouse.pressed ? 0.9 : mouse.containsMouse ? 1.1 : 1

                                Behavior on scale {
                                    Anim { duration: Appearance.anim.fast }
                                }
                            }
                        }

                        // One dot for each window
                        GridLayout {
                            columns: win.vertical ? 1 : -1
                            rows: win.vertical ? -1 : 1
                            columnSpacing: 3
                            rowSpacing: 3
                            anchors.horizontalCenter: win.vertical ? undefined : parent.horizontalCenter
                            anchors.verticalCenter: win.vertical ? parent.verticalCenter : undefined
                            anchors.bottom: win.vertical ? undefined : parent.bottom
                            anchors.left: win.vertical ? parent.left : undefined

                            Repeater {
                                model: Math.min(4, slot.group.windows.length)

                                Rectangle {
                                    implicitWidth: slot.active && !win.vertical ? 8 : 4
                                    implicitHeight: slot.active && win.vertical ? 8 : 4
                                    radius: 2
                                    color: slot.active ? Theme.primary : Theme.overSurfaceVariant
                                }
                            }
                        }

                        Rectangle {
                            // Unread notifications
                            readonly property int count: Config.dock.badges ? Notifs.countFor(slot.modelData, slot.app?.name ?? "") : 0
                            visible: count > 0
                            anchors.top: parent.top
                            anchors.right: parent.right
                            width: Math.max(height, badge.implicitWidth + 6)
                            height: 16
                            radius: 8
                            color: Theme.error

                            StyledText {
                                id: badge
                                anchors.centerIn: parent
                                text: parent.count > 99 ? "99+" : parent.count
                                font.pixelSize: 10
                                font.weight: 700
                                color: Theme.overError
                            }
                        }

                        DropArea {
                            id: drop
                            anchors.fill: parent
                            onDropped: event => {
                                const id = event.source.appId;
                                const rest = Config.apps.pinned.filter(p => p !== id);
                                const at = rest.indexOf(slot.modelData);
                                event.accept();
                                if (id && id !== slot.modelData)
                                    Config.apps.pinned = at < 0 ? [...rest, id] : [...rest.slice(0, at), id, ...rest.slice(at)];
                            }
                        }

                        PressArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            drag.target: face
                            drag.threshold: 10
                            onContainsMouseChanged: containsMouse ? preview.enter(slot, slot.group) : preview.leave()
                            onReleased: {
                                face.Drag.drop();
                                face.x = 0;
                                face.y = 0;
                            }
                            onUsed: button => {
                                preview.close();
                                if (button === Qt.RightButton)
                                    menu.open(slot, win.entriesFor(slot.group));
                                else if (button === Qt.MiddleButton)
                                    Apps.launch(slot.app, null);
                                else
                                    win.click(slot.group);
                            }
                            onWheel: event => {
                                const n = slot.group.windows.length;
                                const active = slot.group.windows.findIndex(t => t.activated);
                                if (n > 1)
                                    win.focus(slot.group.windows[(active + (event.angleDelta.y < 0 ? 1 : n - 1)) % n]);
                            }
                        }
                    }
                }
            }
        }
    }
}
