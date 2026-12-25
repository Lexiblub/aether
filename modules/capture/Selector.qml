import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Lies over the screens with a still picture of them, to choose a part. */
Variants {
    id: all

    model: Quickshell.screens

    PanelWindow {
        id: win

        required property var modelData
        readonly property string picture: Capture.pictures[screen?.name] ?? ""
        readonly property bool main: screen === Windows.screen || Quickshell.screens.length === 1
        // How many pixels of the picture are one unit of the screen
        readonly property real density: still.sourceSize.width > 0 ? still.sourceSize.width / width : 1

        // The windows on it, the uppermost first
        readonly property var windows: {
            const monitor = Hyprland.monitorFor(screen);
            if (!monitor)
                return [];
            const special = monitor.lastIpcObject?.specialWorkspace?.name ?? "";
            return Windows.clients.filter(w => w.monitor === monitor.id && (w.pinned || w.workspace === special && special || w.workspaceId === monitor.activeWorkspace?.id && !w.minimized))
                .map(w => ({ x: w.x - monitor.x, y: w.y - monitor.y, w: w.w, h: w.h, up: (w.workspace === special && special ? 4 : 0) + (w.fullscreen ? 2 : 0) + (w.floating ? 1 : 0) }))
                .sort((a, b) => b.up - a.up);
        }

        property bool dragging: false
        property point from: Qt.point(0, 0)
        property var part: null         // { x, y, w, h } or null

        screen: modelData
        visible: Visibilities.current === "capture" && picture !== ""
        color: "black"
        anchors { left: true; right: true; top: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "aether-region"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible && main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        function windowAt(x: real, y: real): var {
            return windows.find(w => x >= w.x && y >= w.y && x < w.x + w.w && y < w.y + w.h) ?? null;
        }

        /** Cuts a part out of the still picture. 'larger' makes small letters easier to read. */
        function cut(part, file: string, larger: real, done): void {
            const x = Math.max(0, Math.round(part.x * density)), y = Math.max(0, Math.round(part.y * density));
            const w = Math.min(still.sourceSize.width - x, Math.round((part.x + part.w) * density) - x);
            const h = Math.min(still.sourceSize.height - y, Math.round((part.y + part.h) * density) - y);
            piece.width = w;
            piece.height = h;
            again.x = -x;
            again.y = -y;
            piece.grabToImage(result => {
                if (result.saveToFile(file))
                    done();
                else
                    Indicator.say("error", `Could not save ${file}`);
            }, Qt.size(w * larger, h * larger));
        }

        function choose(part): void {
            const all = part ?? { x: 0, y: 0, w: width, h: height };
            const mode = Capture.mode;
            if (mode === "part") {
                const done = Capture.forWhom;
                Capture.forWhom = null;
                Capture.cancel();
                return done({ screen: screen.name, x: Math.round(all.x), y: Math.round(all.y), w: Math.round(all.w), h: Math.round(all.h) });
            }
            if (mode === "record") {
                const monitor = Hyprland.monitorFor(screen), wait = Capture.delay;
                Capture.cancel();
                Capture.delay = wait;
                Recorder.start(part ? `${Math.round(part.x + (monitor?.x ?? 0))},${Math.round(part.y + (monitor?.y ?? 0))} ${Math.round(part.w)}x${Math.round(part.h)}` : "", screen.name);
                return;
            }
            const kept = mode === "picture" ? Capture.nameFor(Config.capture.folder, "Screenshot", "png") : `${Capture.place}/${mode}-${Date.now()}.png`;
            const whom = Capture.forWhom;
            cut(all, kept, mode === "text" ? 2 : 1, () => {
                Capture.cancel();
                Capture.forWhom = whom;
                if (mode === "picture")
                    Capture.keep(kept);
                else if (mode === "pin")
                    Capture.pin(kept, all.x, all.y, all.w, all.h);
                else
                    Capture.read(mode, kept);
            });
        }

        onVisibleChanged: {
            part = null;
            dragging = false;
        }

        // What gets saved. It lies behind the picture.
        Item {
            id: piece
            clip: true
            Image {
                id: again
                source: still.source
                smooth: false
            }
        }

        Image {
            id: still
            anchors.fill: parent
            source: win.picture ? `file://${win.picture}` : ""
            smooth: win.density % 1 !== 0
        }

        // Everything but the chosen part is dark
        Repeater {
            model: Capture.mode === "color" ? [] : [0, 1, 2, 3]

            Rectangle {
                required property int modelData
                readonly property var hole: win.part ?? { x: win.width / 2, y: win.height / 2, w: 0, h: 0 }

                x: modelData === 3 ? hole.x + hole.w : 0
                y: [0, hole.y + hole.h, hole.y, hole.y][modelData]
                width: modelData < 2 ? win.width : modelData === 2 ? hole.x : win.width - x
                height: modelData === 0 ? hole.y : modelData === 1 ? win.height - y : hole.h
                color: "#80000000"
            }
        }

        Rectangle {
            visible: win.part !== null && Capture.mode !== "color"
            x: (win.part?.x ?? 0) - 2
            y: (win.part?.y ?? 0) - 2
            width: (win.part?.w ?? 0) + 4
            height: (win.part?.h ?? 0) + 4
            color: "transparent"
            border.width: 2
            border.color: Theme.primary
        }

        StyledRect {
            // How large it is, in pixels
            visible: win.part !== null && Capture.mode !== "color"
            readonly property real under: (win.part?.y ?? 0) + (win.part?.h ?? 0) + 8
            x: Math.max(4, Math.min(win.width - width - 4, win.part?.x ?? 0))
            y: under + height < win.height ? under : (win.part?.y ?? 0) + 8
            width: size.implicitWidth + 16
            height: 24
            radius: 12
            color: Theme.surfaceContainer

            StyledText {
                id: size
                anchors.centerIn: parent
                text: win.part ? `${Math.round(win.part.w * win.density)} × ${Math.round(win.part.h * win.density)}` : ""
                font.pixelSize: Appearance.font.small
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.CrossCursor

            onPressed: event => {
                win.from = Qt.point(event.x, event.y);
                win.dragging = false;
            }
            onPositionChanged: event => {
                if (Capture.mode === "color")
                    return;
                if (pressed && (win.dragging || Math.abs(event.x - win.from.x) + Math.abs(event.y - win.from.y) > 6)) {
                    win.dragging = true;
                    const x = Math.max(0, Math.min(win.from.x, event.x)), y = Math.max(0, Math.min(win.from.y, event.y));
                    win.part = { x, y, w: Math.min(win.width, Math.max(win.from.x, event.x)) - x, h: Math.min(win.height, Math.max(win.from.y, event.y)) - y };
                } else if (!pressed) {
                    win.part = win.windowAt(event.x, event.y);
                }
            }
            onReleased: event => {
                if (event.button === Qt.RightButton)
                    return Capture.cancel();
                if (Capture.mode === "color") {
                    const color = loupe.colorAt(event.x, event.y);
                    Capture.cancel();
                    return Capture.pick(color);
                }
                const small = !win.dragging || win.part.w < 3 || win.part.h < 3;
                win.dragging = false;
                win.choose(small ? win.windowAt(event.x, event.y) : win.part);
            }
            onExited: {
                if (!pressed)
                    win.part = null;
            }
        }

        // ----- the color under the pointer, much larger -----
        Item {
            id: loupe

            readonly property int zoom: 11
            property var bytes: null
            property int start: 0
            property int stride: 0

            // The picture is plain numbers, three for each pixel, after a short header
            function read(): void {
                raw.path = win.picture;
                const all = new Uint8Array(raw.data());
                let lines = 0, i = 0;
                while (lines < 3 && i < 64)
                    if (all[i++] === 10)
                        lines++;
                start = i;
                stride = still.sourceSize.width * 3;
                bytes = all;
            }

            function colorAt(x: real, y: real): color {
                const at = start + Math.floor(y * win.density) * stride + Math.floor(x * win.density) * 3;
                return bytes ? Qt.rgba(bytes[at] / 255, bytes[at + 1] / 255, bytes[at + 2] / 255, 1) : "black";
            }

            readonly property bool wanted: Capture.mode === "color" && win.visible
            onWantedChanged: {
                if (wanted)
                    return read();
                bytes = null;
                raw.path = "";
            }
            readonly property color color: bytes && mouse.containsMouse ? colorAt(mouse.mouseX, mouse.mouseY) : "black"

            visible: wanted && mouse.containsMouse
            x: mouse.mouseX + (mouse.mouseX + 200 > win.width ? -width - 20 : 20)
            y: mouse.mouseY + (mouse.mouseY + 210 > win.height ? -height - 20 : 20)
            width: 165
            height: 200

            FileView {
                id: raw
                blockLoading: true
                printErrors: false
            }

            StyledRect {
                anchors.fill: parent
                color: Theme.surfaceContainer
                border.width: 2
                border.color: loupe.color

                Item {
                    x: 6; y: 6
                    width: 153
                    height: 153
                    clip: true

                    Image {
                        source: loupe.wanted ? still.source : ""
                        smooth: false
                        width: sourceSize.width * loupe.zoom
                        height: sourceSize.height * loupe.zoom
                        x: 76.5 - (Math.floor(mouse.mouseX * win.density) + 0.5) * loupe.zoom
                        y: 76.5 - (Math.floor(mouse.mouseY * win.density) + 0.5) * loupe.zoom
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: loupe.zoom + 2
                        height: loupe.zoom + 2
                        color: "transparent"
                        border.width: 1
                        border.color: loupe.color.hslLightness > 0.5 ? "black" : "white"
                    }
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 10
                    text: Capture.format(loupe.color)
                    font.weight: 600
                    font.pixelSize: Appearance.font.small
                }
            }
        }

        // ----- what to do with it -----
        StyledRect {
            id: bar

            visible: win.main
            opacity: win.dragging ? 0 : 1
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 28
            width: Math.min(parent.width - 20, tools.implicitWidth + Appearance.padding.normal * 2)
            height: tools.implicitHeight + Appearance.padding.normal * 2
            radius: Appearance.rounding.large
            color: Theme.surface
            border.width: 1
            border.color: Theme.outlineVariant

            Behavior on opacity {
                Anim { duration: Appearance.anim.fast }
            }

            MouseArea {
                // Clicks beside a button are not for the screen below
                anchors.fill: parent
            }

            ColumnLayout {
                id: tools
                anchors.centerIn: parent
                spacing: Appearance.padding.small

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4

                    visible: Capture.mode !== "part"

                    Repeater {
                        model: Capture.modes

                        TextButton {
                            required property var modelData
                            required property int index
                            kind: Capture.mode === modelData.id ? "filled" : "plain"
                            icon: modelData.icon
                            text: modelData.name
                            onClicked: Capture.mode = modelData.id
                        }
                    }

                    IconButton {
                        icon: "close"
                        iconSize: Appearance.font.large
                        onClicked: Capture.cancel()
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Appearance.padding.small

                    component Choice: TextButton {
                        property bool on: false
                        implicitHeight: 30
                        kind: on ? "tonal" : "plain"
                    }

                    StyledText {
                        Layout.rightMargin: Appearance.padding.small
                        readonly property var need: Capture.modes.find(m => m.id === Capture.mode)?.needs ?? ""
                        text: need && !Capture.tools[need] ? `This needs ${need === "zbarimg" ? "zbar" : need}, which is not installed`
                            : Capture.mode === "color" ? "Click a color to copy it"
                            : Capture.mode === "part" ? "Drag over the part that the others may see" : "Drag over a part, click a window, or press Enter for the whole screen"
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                    Choice {
                        visible: Capture.mode === "part"
                        icon: "arrow_back"
                        text: "Back"
                        onClicked: Capture.cancel()
                    }
                    Choice {
                        visible: Capture.mode === "picture"
                        icon: "edit"
                        text: "Edit it"
                        on: Config.capture.edit
                        onClicked: Config.capture.edit = !on
                    }
                    Choice {
                        visible: Capture.mode === "picture"
                        icon: "arrow_selector_tool"
                        text: "Pointer"
                        on: Config.capture.pointer
                        onClicked: {
                            Config.capture.pointer = !on;
                            Capture.freeze();
                        }
                    }
                    Choice {
                        visible: Capture.mode === "record"
                        icon: "volume_up"
                        text: "Sound"
                        on: Config.capture.sound
                        onClicked: Config.capture.sound = !on
                    }
                    Choice {
                        visible: Capture.mode === "record"
                        icon: "mic"
                        text: "Microphone"
                        on: Config.capture.microphone
                        onClicked: Config.capture.microphone = !on
                    }
                    Choice {
                        visible: Capture.mode === "record"
                        icon: "gif_box"
                        text: "As a GIF"
                        on: Config.capture.gif
                        onClicked: Config.capture.gif = !on
                    }
                    Repeater {
                        model: Capture.mode === "color" || Capture.mode === "part" ? 0 : [3, 10]

                        Choice {
                            required property int modelData
                            icon: "timer"
                            text: `In ${modelData} s`
                            on: Capture.delay === modelData
                            onClicked: {
                                Capture.delay = on ? 0 : modelData;
                                // A video starts that much later. A picture shows how it looks then
                                if (Capture.mode !== "record")
                                    Capture.freeze();
                            }
                        }
                    }
                }
            }
        }

        // ----- keys -----
        Item {
            focus: true
            Keys.onPressed: event => {
                const n = event.key - Qt.Key_1;
                if (event.key === Qt.Key_Escape)
                    Capture.cancel();
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                    Capture.mode === "color" ? undefined : win.choose(null);
                else if (n >= 0 && n < Capture.modes.length)
                    Capture.mode = Capture.modes[n].id;
                else if (event.key === Qt.Key_Tab)
                    Capture.mode = Capture.modes[(Capture.modes.findIndex(m => m.id === Capture.mode) + 1) % Capture.modes.length].id;
                else
                    return;
                event.accepted = true;
            }
        }
    }
}
