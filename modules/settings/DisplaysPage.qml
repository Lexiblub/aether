import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    // What you changed and did not apply yet: { name: spec }
    property var draft: ({})
    property string chosen: ""

    readonly property var screens: Screens.all
    readonly property var screen: screens.find(s => s.name === chosen) ?? screens[0] ?? null
    readonly property var now: screen ? of(screen) : ({})
    readonly property bool changed: Object.keys(draft).length > 0

    Component.onCompleted: Screens.refresh(() => Screens.readLights())

    Connections {
        target: Screens
        function onAllChanged(): void {
            if (!Screens.trial)
                page.draft = {};
        }
    }

    function of(s): var {
        return draft[s.name] ?? Screens.spec(s);
    }

    function set(s, what): void {
        const next = Object.assign({}, of(s), what);
        if (what.disabled === false) {
            delete next.disabled;
            next.mode = next.mode ?? "preferred";
            next.position = next.position ?? "auto";
            next.scale = next.scale ?? "auto";
        }
        if (what.mirror === "")
            delete next.mirror;
        draft = Object.assign({}, draft, { [s.name]: next });
    }

    /** Its place and size, in the points that windows are measured in. */
    function area(s): var {
        const spec = of(s);
        const [w, h] = (/^\d+x\d+/.test(spec.mode ?? "") ? spec.mode : `${s.width}x${s.height}`).match(/\d+/g).map(Number);
        const scale = parseFloat(spec.scale) || s.scale || 1;
        const [x, y] = /^-?\d+x-?\d+$/.test(spec.position ?? "") ? spec.position.split("x").map(Number) : [s.x, s.y];
        const turned = (spec.transform ?? 0) % 2 === 1;
        return { x, y, w: (turned ? h : w) / scale, h: (turned ? w : h) / scale };
    }

    readonly property var visibleOnes: screens.filter(s => !of(s).disabled && !of(s).mirror)

    /** Puts a screen beside the others, without a gap or an overlap. */
    function drop(s, x: real, y: real): void {
        const mine = area(s);
        const rest = visibleOnes.filter(o => o.name !== s.name).map(o => area(o));
        if (!rest.length)
            return;
        let best = null;
        const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
        for (const o of rest) {
            // Edges that are almost in line snap together
            const line = (v, a, b) => Math.abs(v - a) < 120 ? a : Math.abs(v - b) < 120 ? b : v;
            const along = line(clamp(y, o.y - mine.h + 100, o.y + o.h - 100), o.y, o.y + o.h - mine.h);
            const across = line(clamp(x, o.x - mine.w + 100, o.x + o.w - 100), o.x, o.x + o.w - mine.w);
            for (const [px, py] of [[o.x + o.w, along], [o.x - mine.w, along], [across, o.y + o.h], [across, o.y - mine.h]]) {
                if (rest.some(r => px < r.x + r.w - 1 && px + mine.w > r.x + 1 && py < r.y + r.h - 1 && py + mine.h > r.y + 1))
                    continue;
                const far = Math.hypot(px - x, py - y);
                if (!best || far < best.far)
                    best = { far, x: px, y: py };
            }
        }
        if (!best)
            return;
        // The one at the top left is at 0, 0
        const places = visibleOnes.map(o => o.name === s.name ? { s, x: best.x, y: best.y } : { s: o, x: area(o).x, y: area(o).y });
        const left = Math.min(...places.map(p => p.x)), top = Math.min(...places.map(p => p.y));
        for (const p of places)
            set(p.s, { position: `${Math.round(p.x - left)}x${Math.round(p.y - top)}` });
    }

    // ----- the picture of all screens -----

    StyledRect {
        id: map
        Layout.fillWidth: true
        implicitHeight: 260
        radius: Appearance.rounding.large
        color: Theme.surfaceContainer

        readonly property var areas: page.visibleOnes.map(s => page.area(s))
        readonly property real minX: Math.min(0, ...areas.map(a => a.x))
        readonly property real minY: Math.min(0, ...areas.map(a => a.y))
        readonly property real wide: Math.max(1, ...areas.map(a => a.x + a.w)) - minX
        readonly property real high: Math.max(1, ...areas.map(a => a.y + a.h)) - minY
        readonly property real zoom: Math.min((width - 60) / wide, (height - 50) / high, 0.2)
        readonly property real startX: (width - wide * zoom) / 2 - minX * zoom
        readonly property real startY: (height - high * zoom) / 2 - minY * zoom

        Repeater {
            model: page.visibleOnes.map(s => s.name)

            Rectangle {
                id: box
                required property string modelData
                readonly property var one: page.screens.find(s => s.name === modelData)
                readonly property var place: page.area(one)
                readonly property bool active: page.screen?.name === modelData

                x: map.startX + place.x * map.zoom
                y: map.startY + place.y * map.zoom
                width: place.w * map.zoom
                height: place.h * map.zoom
                radius: 6
                color: active ? Theme.primaryContainer : Theme.surfaceContainerHighest
                border.width: 2
                border.color: active ? Theme.primary : Theme.outline

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - 12
                    spacing: 0
                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: Screens.label(box.one)
                        font.weight: 600
                        color: box.active ? Theme.overPrimaryContainer : Theme.overSurface
                    }
                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: `${Math.round(box.place.w)} × ${Math.round(box.place.h)}`
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: page.visibleOnes.length > 1 ? Qt.OpenHandCursor : Qt.ArrowCursor
                    drag.target: page.visibleOnes.length > 1 ? box : null
                    onPressed: page.chosen = box.modelData
                    onReleased: {
                        const x = (box.x - map.startX) / map.zoom, y = (box.y - map.startY) / map.zoom;
                        if (drag.active)
                            page.drop(box.one, x, y);
                        box.x = Qt.binding(() => map.startX + box.place.x * map.zoom);
                        box.y = Qt.binding(() => map.startY + box.place.y * map.zoom);
                    }
                }
            }
        }
    }

    Note {
        visible: page.visibleOnes.length > 1
        text: "Drag them to where they stand on your desk."
    }

    RowLayout {
        Layout.fillWidth: true
        visible: page.changed
        spacing: Appearance.padding.small

        StyledText {
            Layout.fillWidth: true
            text: "Not used yet"
            color: Theme.overSurfaceVariant
        }
        TextButton {
            text: "Forget the changes"
            kind: "plain"
            onClicked: page.draft = {}
        }
        TextButton {
            kind: "filled"
            text: "Try it"
            onClicked: Screens.attempt(page.draft)
        }
    }

    SettingsGroup {
        visible: page.screen !== null
        title: (Screens.isLaptop(page.screen) ? "Laptop" : page.screen?.description || page.screen?.name || "").toUpperCase()

        // Every screen, also those that are switched off
        OptionChoice {
            visible: page.screens.length > 1
            label: "Screen"
            options: page.screens.map(s => s.name)
            names: page.screens.reduce((all, s) => Object.assign(all, { [s.name]: Screens.label(s) }), {})
            current: page.screen?.name ?? ""
            onSelected: v => page.chosen = v
        }
        OptionToggle {
            visible: page.screens.length > 1
            enabled: page.now.disabled || page.visibleOnes.length > 1
            label: "Use this screen"
            checked: !page.now.disabled
            onToggled: v => page.set(page.screen, { disabled: !v })
        }
        OptionSelect {
            id: resolution
            enabled: !page.now.disabled

            // "1920x1080@60.00Hz", the best refresh rate of each size first
            readonly property var modes: [...new Set(page.screen?.availableModes ?? [])].map(m => m.replace("Hz", ""))
            readonly property var sizes: [...new Set(modes.map(m => m.split("@")[0]))]
            readonly property string size: (page.now.mode ?? "").split("@")[0]

            label: "Resolution"
            entries: sizes.map(s => ({ name: s.replace("x", " × "), value: s }))
            current: size
            shown: size === "preferred" ? "The best one" : size.replace("x", " × ")
            onSelected: v => page.set(page.screen, { mode: modes.filter(m => m.startsWith(`${v}@`)).sort((a, b) => parseFloat(b.split("@")[1]) - parseFloat(a.split("@")[1]))[0] })
        }
        OptionChoice {
            enabled: !page.now.disabled
            visible: options.length > 1
            label: "Pictures per second"
            options: resolution.modes.filter(m => m.startsWith(`${resolution.size}@`)).map(m => m.split("@")[1]).sort((a, b) => b - a).slice(0, 8)
            names: options.reduce((all, o) => Object.assign(all, { [o]: `${Math.round(parseFloat(o))} Hz` }), {})
            current: options.find(o => Math.abs(parseFloat(o) - parseFloat((page.now.mode ?? "").split("@")[1])) < 0.1) ?? ""
            onSelected: v => page.set(page.screen, { mode: `${resolution.size}@${v}` })
        }
        OptionSlider {
            readonly property var steps: {
                const m = (page.now.mode ?? "").match(/^(\d+)x(\d+)/);
                return Screens.scales(m ? parseInt(m[1]) : page.screen?.width ?? 1920, m ? parseInt(m[2]) : page.screen?.height ?? 1080);
            }
            readonly property real scale: parseFloat(page.now.scale) || page.screen?.scale || 1
            enabled: !page.now.disabled
            label: "Size of everything"
            from: 0
            to: Math.max(1, steps.length - 1)
            stepSize: 1
            value: steps.reduce((best, s, i) => Math.abs(s - scale) < Math.abs(steps[best] - scale) ? i : best, 0)
            fmt: v => `${Math.round((steps[Math.round(v)] ?? 1) * 100)}%`
            onMoved: v => page.set(page.screen, { scale: steps[Math.round(v)] })
        }
        OptionChoice {
            enabled: !page.now.disabled
            label: "Turned"
            options: ["0", "1", "2", "3"]
            names: ({ 0: "No", 1: "90° left", 2: "Upside down", 3: "90° right" })
            current: `${(page.now.transform ?? 0) % 4}`
            onSelected: v => page.set(page.screen, { transform: parseInt(v) })
        }
        OptionChoice {
            enabled: !page.now.disabled
            visible: page.screens.length > 1
            label: "Show the same as"
            options: ["", ...page.screens.filter(s => s.name !== page.screen?.name && !page.of(s).mirror).map(s => s.name)]
            names: Object.assign({ "": "Its own picture" }, page.screens.reduce((all, s) => Object.assign(all, { [s.name]: Screens.label(s) }), {}))
            current: page.now.mirror ?? ""
            onSelected: v => page.set(page.screen, { mirror: v })
        }
        OptionChoice {
            enabled: !page.now.disabled
            label: "Variable refresh rate"
            desc: "Smoother games on screens that can do it (FreeSync, G-Sync). Some flicker in dark scenes"
            options: ["0", "1", "2"]
            names: ({ 0: "Off", 1: "Always", 2: "Only in fullscreen" })
            current: `${page.now.vrr ?? HyprConf.current["misc.vrr"] ?? 0}`
            Component.onCompleted: HyprConf.read(["misc.vrr"])
            onSelected: v => page.set(page.screen, { vrr: parseInt(v) })
        }
        OptionToggle {
            enabled: !page.now.disabled
            label: "Finer colors"
            desc: "10 bits for each color, if the screen can do that. Not every screen recorder can"
            checked: page.now.bitdepth === 10
            onToggled: v => page.set(page.screen, { bitdepth: v ? 10 : 8 })
        }
        TextButton {
            visible: page.screen !== null && HyprConf.monitors[Screens.selector(page.screen)] !== undefined
            icon: "undo"
            text: "Back to what my own config says"
            onClicked: Screens.reset(page.screen)
        }
    }

    SettingsGroup {
        title: "BRIGHTNESS OF OTHER SCREENS"
        visible: Screens.others.length > 0

        Repeater {
            model: Screens.lights

            OptionSlider {
                required property var modelData
                label: modelData.name
                value: modelData.value
                onMoved: v => Screens.dim(modelData, v)
            }
        }
        Note {
            visible: Screens.lights.length === 0
            text: Screens.canDim ? "Looking for screens that let the laptop change their brightness…" : "Install ddcutil to change the brightness of a screen on a cable."
        }
    }

    SettingsGroup {
        title: "WHEN YOU CLOSE THE LID"

        OptionToggle {
            label: "Turn off the laptop's own screen if there is another one"
            desc: "Its windows move over. Without another screen, the laptop goes to sleep"
            checked: Config.windows.lidOff
            onToggled: v => Config.windows.lidOff = v
        }
        Note {
            text: "Super + P switches between laptop only, the same on both, side by side and second only."
        }
    }
}
