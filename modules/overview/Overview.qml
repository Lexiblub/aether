import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

/**
 * All workspaces at once. Drag a window to another one, click to go there, or start
 * typing to search for something else.
 */
PanelWindow {
    id: win

    property int chosen: 0      // a place, chosen with the arrow keys
    readonly property var monitors: Hyprland.monitors.values
    readonly property real gap: Appearance.padding.large

    // The numbered workspaces, one more than are in use, and then the ones with a name
    readonly property var places: {
        const used = Windows.clients.map(c => c.workspaceId);
        const last = Math.max(Config.bar.workspaceCount, Hyprland.focusedWorkspace?.id ?? 1, ...used);
        const list = [];
        for (let i = 1; i <= last + (used.includes(last) ? 1 : 0); i++)
            if (!Config.windows.ownWorkspaces || i % 10 > 0 && i % 10 <= Config.bar.workspaceCount && i < Windows.monitors.length * 10 || used.includes(i) || used.includes(i - 1))
                list.push({ id: i, name: `${Windows.numberOf(i)}`, target: `${i}`, used: used.includes(i), screen: Config.windows.ownWorkspaces ? Math.floor((i - 1) / 10) + 1 : 0 });
        const named = new Set(Windows.clients.filter(c => c.workspaceId < 0 && !c.workspace.startsWith("special:")).map(c => c.workspace));
        for (const name of named)
            list.push({ id: 0, name, target: `name:${name}`, used: true });
        return list;
    }
    readonly property var aside: Windows.clients.filter(c => c.workspace.startsWith("special:"))

    // As large as possible
    readonly property real ratio: (screen?.width ?? 16) / (screen?.height ?? 10)
    readonly property var grid: {
        const w = area.width, h = area.height;
        let best = { columns: 1, cell: 0 };
        for (let columns = 1; columns <= places.length; columns++) {
            const rows = Math.ceil(places.length / columns);
            const cell = Math.min((w - gap * (columns - 1)) / columns, ((h - gap * (rows - 1)) / rows) * ratio);
            if (cell > best.cell + 1)
                best = { columns, cell };
        }
        return { columns: best.columns, rows: Math.ceil(places.length / best.columns), w: best.cell, h: best.cell / ratio };
    }

    function placeOf(client): int {
        return places.findIndex(p => p.id ? p.id === client.workspaceId : p.name === client.workspace);
    }

    function isHere(place): bool {
        const now = Hyprland.focusedWorkspace;
        return place.id ? now?.id === place.id : now?.name === place.name;
    }

    function cellX(i: int): real {
        const inRow = Math.min(grid.columns, places.length - Math.floor(i / grid.columns) * grid.columns);
        const width = inRow * grid.w + (inRow - 1) * gap;
        return (area.width - width) / 2 + (i % grid.columns) * (grid.w + gap);
    }

    function cellY(i: int): real {
        const height = grid.rows * grid.h + (grid.rows - 1) * gap;
        return (area.height - height) / 2 + Math.floor(i / grid.columns) * (grid.h + gap);
    }

    function go(place): void {
        Visibilities.close("overview");
        Hypr.dispatch(`hl.dsp.focus({ workspace = ${Hypr.lua(place.target)} })`);
    }

    function opened(): void {
        Windows.refresh(() => chosen = Math.max(0, places.findIndex(p => p.id === Hyprland.focusedWorkspace?.id)));
        keys.forceActiveFocus();
    }

    screen: Windows.screen
    visible: Visibilities.current === "overview"
    onVisibleChanged: {
        if (visible)
            opened();
    }
    Component.onCompleted: {
        if (visible)
            opened();
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aether-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Connections {
        target: Hyprland
        enabled: win.visible

        function onRawEvent(event): void {
            if (/^(openwindow|closewindow|movewindowv2|changefloatingmode|fullscreen|activewindowv2|windowtitlev2)$/.test(event.name))
                again.restart();
        }
    }

    Timer {
        id: again
        interval: 80
        onTriggered: Windows.refresh(null)
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.surface, 0.8)

        TapHandler {
            onTapped: Visibilities.close("overview")
        }
    }

    Item {
        id: keys
        focus: true

        Keys.onPressed: event => {
            const move = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -win.grid.columns, [Qt.Key_Down]: win.grid.columns, [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: -1 }[event.key];
            if (move) {
                const to = win.chosen + move;
                if (to >= 0 && to < win.places.length)
                    win.chosen = to;
                else if (Math.abs(move) === 1)
                    win.chosen = to < 0 ? win.places.length - 1 : 0;
            } else if (event.key === Qt.Key_Escape) {
                Visibilities.close("overview");
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                win.go(win.places[win.chosen]);
            } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9 && event.key - Qt.Key_1 < win.places.length) {
                win.go(win.places[event.key - Qt.Key_1]);
            } else if (/^\S$/.test(event.text)) {
                Visibilities.open("launcher", event.text);
            } else {
                return;
            }
            event.accepted = true;
        }
    }

    Item {
        id: area
        anchors.fill: parent
        anchors.margins: Appearance.padding.larger * 2
        anchors.bottomMargin: shelf.visible ? shelf.height + Appearance.padding.larger * 2 : anchors.margins

        Repeater {
            model: ScriptModel {
                values: win.places
                objectProp: "target"        // keeps the boxes when only a window changes
            }

            StyledRect {
                id: cell

                required property var modelData
                required property int index
                readonly property bool here: win.isHere(modelData)

                x: win.cellX(index)
                y: win.cellY(index)
                width: win.grid.w
                height: win.grid.h
                color: drop.containsDrag ? Theme.secondaryContainer : Theme.raised(Theme.surfaceContainerHigh)
                border.width: index === win.chosen ? 2 : 1
                border.color: index === win.chosen ? Theme.primary : Theme.outlineVariant

                // The wallpaper, faded so that windows and numbers stand out
                ClippingRectangle {
                    id: back
                    readonly property string screenName: Hyprland.workspaces.values.find(w => w.id === cell.modelData.id)?.monitor?.name ?? win.screen?.name ?? ""
                    readonly property string file: WallpaperSvc.pictureFor(screenName)

                    anchors.fill: parent
                    anchors.margins: cell.border.width
                    radius: cell.radius - cell.border.width
                    color: "transparent"
                    opacity: drop.containsDrag ? 0.25 : 0.6

                    Loader {
                        anchors.fill: parent
                        active: !back.file
                        sourceComponent: DrawnWallpaper {
                            kind: WallpaperSvc.drawingFor(back.screenName)
                        }
                    }
                    Image {
                        anchors.fill: parent
                        source: Paths.url(back.file)
                        sourceSize: Qt.size(640, 400)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: !cell.modelData.used
                    text: cell.modelData.name
                    font.pixelSize: Math.max(16, cell.height * 0.3)
                    font.weight: 700
                    color: Theme.alpha(cell.here ? Theme.primary : Theme.overSurface, 0.6)
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Appearance.padding.small
                    visible: cell.modelData.screen > 0 && Windows.monitors.length > 1
                    text: `Screen ${cell.modelData.screen}`
                    font.pixelSize: Appearance.font.small
                    color: Theme.alpha(Theme.overSurfaceVariant, 0.6)
                }

                DropArea {
                    id: drop
                    anchors.fill: parent
                    onDropped: event => {
                        const client = event.source.client;
                        event.accept();
                        if (win.placeOf(client) !== cell.index)
                            Windows.act(client.address, "move", { workspace: cell.modelData.target, follow: false });
                        again.restart();
                    }
                }

                StateLayer {
                    onClicked: win.go(cell.modelData)
                }
            }
        }

        // The number above the windows. Empty workspaces have it in the middle
        Repeater {
            model: ScriptModel {
                values: win.places.filter(p => p.used)
                objectProp: "target"
            }

            StyledRect {
                id: tag

                required property var modelData
                readonly property int place: win.places.findIndex(p => p.target === modelData.target)
                readonly property bool here: win.isHere(modelData)

                x: win.cellX(place) + 7
                y: win.cellY(place) + 7
                z: 5
                width: Math.max(height, number.implicitWidth + 16)
                height: 24
                radius: 12
                color: here ? Theme.primary : Theme.alpha(Theme.surface, 0.85)

                StyledText {
                    id: number
                    anchors.centerIn: parent
                    text: tag.modelData.name
                    font.pixelSize: Appearance.font.small
                    font.weight: 700
                    color: tag.here ? Theme.overPrimary : Theme.overSurface
                }
            }
        }

        Repeater {
            model: ScriptModel {
                values: Windows.clients.filter(c => win.placeOf(c) >= 0).sort((a, b) => (a.floating - b.floating) || (b.order - a.order))
                objectProp: "address"
            }

            Item {
                id: slot

                required property var modelData
                readonly property var client: modelData
                readonly property int place: win.placeOf(client)
                readonly property var monitor: win.monitors.find(m => m.id === client.monitor)
                readonly property var shape: {
                    const m = monitor?.lastIpcObject ?? {};
                    const turned = (m.transform ?? 0) % 2 === 1;
                    const w = (m.width ?? 1920) / (m.scale ?? 1), h = (m.height ?? 1080) / (m.scale ?? 1);
                    return { x: m.x ?? 0, y: m.y ?? 0, w: turned ? h : w, h: turned ? w : h };
                }
                readonly property real zoom: Math.min(win.grid.w / shape.w, win.grid.h / shape.h)

                x: win.cellX(place) + (client.x - shape.x) * zoom
                y: win.cellY(place) + (client.y - shape.y) * zoom
                z: mouse.drag.active ? 10 : 1
                width: Math.max(24, client.w * zoom)
                height: Math.max(20, client.h * zoom)

                StyledRect {
                    id: card

                    readonly property var client: slot.client

                    width: slot.width
                    height: slot.height
                    radius: Appearance.rounding.small
                    color: Theme.surfaceContainer
                    border.width: mouse.containsMouse ? 2 : 1
                    border.color: mouse.containsMouse ? Theme.primary : Theme.outlineVariant
                    opacity: mouse.drag.active ? 0.8 : 1

                    Drag.active: mouse.drag.active
                    Drag.source: card
                    Drag.hotSpot.x: mouse.mouseX
                    Drag.hotSpot.y: mouse.mouseY

                    WindowPicture {
                        anchors.fill: parent
                        anchors.margins: 2
                        handle: slot.client.handle
                        icon: Windows.icon(slot.client.app)
                        live: Config.windows.overviewLive || mouse.containsMouse
                    }

                    AppIcon {
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        anchors.margins: 4
                        visible: card.height > 60
                        name: Windows.icon(slot.client.app)
                        size: 22
                    }

                    PressArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        drag.target: card
                        drag.threshold: 8
                        onReleased: {
                            card.Drag.drop();
                            card.x = 0;
                            card.y = 0;
                        }
                        onUsed: button => {
                            if (button === Qt.MiddleButton)
                                return Windows.close(slot.client.address);
                            if (button === Qt.RightButton)
                                return Windows.minimize(slot.client.address);
                            Visibilities.close("overview");
                            Windows.focus(slot.client.address);
                        }
                    }

                    Hint {
                        text: mouse.drag.active ? "" : slot.client.title || slot.client.app
                    }
                }
            }
        }
    }

    // What is on no workspace: windows that were put away, and scratchpads
    StyledRect {
        id: shelf
        visible: win.aside.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Appearance.padding.larger
        width: Math.min(row.implicitWidth + Appearance.padding.normal * 2, parent.width - Appearance.padding.larger * 2)
        height: 56
        color: Theme.raised(Theme.surfaceContainerHigh)
        radius: Appearance.rounding.full

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: Appearance.padding.small

            Repeater {
                model: win.aside

                StyledRect {
                    id: chip
                    required property var modelData

                    implicitWidth: Math.min(220, content.implicitWidth + Appearance.padding.normal * 2)
                    implicitHeight: 40
                    radius: Appearance.rounding.full
                    color: Theme.raised(Theme.surfaceContainerHighest, Theme.surfaceContainerHigh)

                    RowLayout {
                        id: content
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, 220 - Appearance.padding.normal * 2)
                        spacing: Appearance.padding.small

                        AppIcon {
                            name: Windows.icon(chip.modelData.app)
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: chip.modelData.title || chip.modelData.app
                            font.pixelSize: Appearance.font.small
                        }
                    }

                    StateLayer {
                        onClicked: {
                            Visibilities.close("overview");
                            Windows.focus(chip.modelData.address);
                        }
                    }
                }
            }
        }
    }
}
