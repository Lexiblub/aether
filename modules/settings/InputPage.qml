import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    // ----- keyboard layouts -----

    readonly property list<string> names: `${HyprConf.current["input.kb_layout"] ?? ""}`.split(",").map(s => s.trim()).filter(s => s)
    readonly property list<string> variants: `${HyprConf.current["input.kb_variant"] ?? ""}`.split(",").map(s => s.trim())
    readonly property list<string> extras: `${HyprConf.current["input.kb_options"] ?? ""}`.split(",").map(s => s.trim()).filter(s => s)

    property list<var> known: []        // { layout, variant, name }: every layout there is
    property var devices: ({})

    Component.onCompleted: {
        HyprConf.read(["input.kb_layout", "input.kb_variant", "input.kb_options"]);
        Hypr.json("devices", d => devices = d);
    }

    FileView {
        path: "/usr/share/X11/xkb/rules/base.lst"
        onLoaded: {
            let part = "";
            const list = [], names = {};
            for (const line of text().split("\n")) {
                if (line.startsWith("!")) {
                    part = line.slice(1).trim();
                    continue;
                }
                const m = line.match(/^\s+(\S+)\s+(.*)$/);
                if (!m)
                    continue;
                if (part === "layout") {
                    names[m[1]] = m[2];
                    list.push({ layout: m[1], variant: "", name: m[2] });
                } else if (part === "variant") {
                    const v = m[2].match(/^(\S+): (.*)$/);
                    if (v)
                        list.push({ layout: v[1], variant: m[1], name: v[2] });
                }
            }
            page.known = list;
        }
    }

    function nameOf(layout: string, variant: string): string {
        return known.find(k => k.layout === layout && k.variant === (variant || ""))?.name ?? (variant ? `${layout} (${variant})` : layout);
    }

    function setLayouts(list): void {
        HyprConf.set("input.kb_variant", list.map(l => l.variant).join(","));
        HyprConf.set("input.kb_layout", list.map(l => l.layout).join(","));
    }
    readonly property var chosen: names.map((n, i) => ({ layout: n, variant: variants[i] ?? "" }))

    /** One of a family of options, such as all that start with "grp:". */
    function extra(family): string {
        return extras.find(e => family.includes(e)) ?? "";
    }
    function setExtra(family, value: string): void {
        HyprConf.set("input.kb_options", [...extras.filter(e => !family.includes(e)), ...(value ? [value] : [])].join(","));
    }

    component Extra: OptionChoice {
        property var family: ({})       // { option: name }
        options: ["", ...Object.keys(family)]
        names: Object.assign({ "": "As usual" }, family)
        current: page.extra(Object.keys(family))
        onSelected: v => page.setExtra(Object.keys(family), v)
    }

    SettingsGroup {
        title: "KEYBOARD"

        StyledText {
            text: "Layouts"
        }
        Repeater {
            model: page.chosen

            RowLayout {
                id: row
                required property var modelData
                required property int index
                Layout.fillWidth: true

                MaterialIcon {
                    text: "keyboard"
                    color: row.index === 0 ? Theme.primary : Theme.overSurfaceVariant
                }
                StyledText {
                    Layout.fillWidth: true
                    text: page.nameOf(row.modelData.layout, row.modelData.variant) + (row.index === 0 && page.chosen.length > 1 ? "  (first)" : "")
                }
                IconButton {
                    visible: row.index > 0
                    icon: "arrow_upward"
                    iconSize: Appearance.font.large
                    onClicked: {
                        const list = [...page.chosen];
                        const [moved] = list.splice(row.index, 1);
                        list.splice(row.index - 1, 0, moved);
                        page.setLayouts(list);
                    }
                }
                IconButton {
                    visible: page.chosen.length > 1
                    icon: "delete"
                    iconSize: Appearance.font.large
                    onClicked: page.setLayouts(page.chosen.filter((l, i) => i !== row.index))
                }
            }
        }
        StyledTextField {
            id: finder
            Layout.fillWidth: true
            placeholderText: "Add a layout: type a language or a country"
        }
        Flow {
            Layout.fillWidth: true
            visible: finder.text.length > 1
            spacing: Appearance.padding.small

            Repeater {
                model: finder.text.length > 1 ? page.known.filter(k => `${k.name} ${k.layout} ${k.variant}`.toLowerCase().includes(finder.text.toLowerCase())).slice(0, 12) : []

                TextButton {
                    required property var modelData
                    text: modelData.name
                    icon: "add"
                    onClicked: {
                        page.setLayouts([...page.chosen, modelData]);
                        finder.clear();
                    }
                }
            }
        }
        RowLayout {
            HyprReset {
                path: "input.kb_layout"
            }
            StyledText {
                visible: HyprConf.isSet("input.kb_layout")
                text: "Back to the layouts of your own config"
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }
        Extra {
            visible: page.chosen.length > 1
            label: "Switch the layout with"
            desc: "Or with a click on the button in the bar"
            family: ({ "grp:alt_shift_toggle": "Alt + Shift", "grp:ctrl_shift_toggle": "Ctrl + Shift", "grp:caps_toggle": "Caps Lock", "grp:shifts_toggle": "Both Shift keys", "grp:rctrl_toggle": "Right Ctrl" })
        }
        OptionToggle {
            visible: page.chosen.length > 1
            label: "Each window remembers its layout"
            desc: "New windows begin with the first one"
            checked: Config.input.layoutPerWindow
            onToggled: v => Config.input.layoutPerWindow = v
        }
        Extra {
            label: "Caps Lock"
            family: ({ "caps:escape": "Escape", "ctrl:nocaps": "Ctrl", "caps:swapescape": "Swap with Escape", "caps:backspace": "Backspace", "caps:none": "Nothing" })
        }
        Extra {
            label: "Compose key"
            desc: "For signs that your keyboard does not have: Compose, then \" and a makes ä"
            family: ({ "compose:ralt": "Right Alt", "compose:rctrl": "Right Ctrl", "compose:menu": "Menu", "compose:caps": "Caps Lock" })
        }
        HyprToggle {
            path: "input.numlock_by_default"
            label: "Num Lock on at the start"
        }
        HyprSlider {
            path: "input.repeat_delay"
            label: "A key repeats after"
            from: 150; to: 1000; stepSize: 10
            fmt: v => `${Math.round(v)} ms`
        }
        HyprSlider {
            path: "input.repeat_rate"
            label: "Speed of the repeats"
            from: 5; to: 80
            fmt: v => `${Math.round(v)} per second`
        }
        StyledTextField {
            Layout.fillWidth: true
            placeholderText: "Try it here"
        }
    }

    SettingsGroup {
        title: "MOUSE AND TOUCHPAD"

        HyprSlider {
            path: "input.sensitivity"
            label: "Speed of the pointer"
            from: -1; to: 1; stepSize: 0.05
            fmt: v => v === 0 ? "normal" : `${v > 0 ? "+" : "−"}${Math.abs(Math.round(v * 100))}%`
        }
        HyprChoice {
            path: "input.accel_profile"
            label: "Acceleration"
            desc: "Further if you move faster, or always the same, which many prefer for games"
            values: ["", "adaptive", "flat"]
            names: ["Default", "Faster is further", "Always the same"]
        }
        HyprChoice {
            path: "input.follow_mouse"
            label: "Which window gets what you type"
            values: [1, 2, 0]
            names: ["The one under the pointer", "The one you click, but you can scroll in others", "Only the one you click"]
        }
        HyprToggle {
            path: "input.left_handed"
            label: "Left-handed"
            desc: "Swaps the left and the right button"
        }
        HyprToggle {
            path: "input.natural_scroll"
            label: "Mouse wheel moves the page, not the view"
        }
        HyprSlider {
            path: "input.scroll_factor"
            label: "Speed of the mouse wheel"
            from: 0.2; to: 4; stepSize: 0.1
            fmt: v => `${v.toFixed(1)}×`
        }
        HyprChoice {
            path: "input.scroll_method"
            label: "Scroll without a wheel"
            desc: "For a TrackPoint or a trackball: hold the middle button and move"
            values: ["", "on_button_down", "no_scroll"]
            names: ["Default", "With a button", "Never"]
        }
        HyprToggle {
            path: "cursor.inactive_timeout"
            on: 5
            off: 0
            label: "Hide the pointer when it does not move"
        }
        HyprToggle {
            path: "cursor.hide_on_key_press"
            label: "Hide the pointer while you type"
        }
    }

    SettingsGroup {
        title: "TOUCHPAD"
        visible: Touchpad.available

        OptionToggle {
            label: "Touchpad"
            desc: "The touchpad key of the laptop does the same"
            checked: Touchpad.on
            onToggled: Touchpad.toggle()
        }
        OptionToggle {
            label: "Off while a mouse is connected"
            checked: Config.input.touchpadOffWithMouse
            onToggled: v => Config.input.touchpadOffWithMouse = v
        }
        HyprToggle {
            path: "input.touchpad.tap_to_click"
            label: "Tap to click"
        }
        HyprToggle {
            path: "input.touchpad.natural_scroll"
            label: "Fingers move the page"
            desc: "As on a phone"
        }
        HyprToggle {
            path: "input.touchpad.disable_while_typing"
            label: "Off while you type"
        }
        HyprToggle {
            path: "input.touchpad.clickfinger_behavior"
            label: "Press with two fingers for a right click"
            desc: "Otherwise the corner at the bottom right does that"
        }
        HyprSlider {
            path: "input.touchpad.scroll_factor"
            label: "Speed of scrolling on the touchpad"
            from: 0.1; to: 3; stepSize: 0.1
            fmt: v => `${v.toFixed(1)}×`
        }
        HyprToggle {
            path: "input.touchpad.tap_and_drag"
            label: "Tap, then hold to drag"
        }
        HyprChoice {
            path: "input.touchpad.drag_3fg"
            label: "Drag with more fingers"
            values: [0, 1, 2]
            names: ["Off", "Three fingers", "Four fingers"]
        }
        HyprToggle {
            path: "input.touchpad.middle_button_emulation"
            label: "Both buttons together make a middle click"
        }
    }

    SettingsGroup {
        title: "GESTURES"

        OptionToggle {
            label: "Gestures with three and four fingers"
            desc: "Three fingers sideways: the next workspace. Up: the overview. Down: put the window away. Four fingers up: the launcher"
            checked: Config.input.gestures
            onToggled: v => {
                Config.input.gestures = v;
                HyprConf.readAgain();
            }
        }
        HyprToggle {
            path: "gestures.workspace_swipe_touch"
            label: "Swipe between workspaces on the touchscreen"
            desc: "From the edge of the screen"
        }
        HyprToggle {
            path: "gestures.workspace_swipe_invert"
            label: "Turn the direction around"
        }
        HyprToggle {
            path: "gestures.workspace_swipe_forever"
            label: "Go further than one workspace"
        }
        HyprSlider {
            path: "gestures.workspace_swipe_distance"
            label: "How far to swipe"
            from: 100; to: 900; stepSize: 20
            fmt: v => `${Math.round(v)}`
        }
    }

    SettingsGroup {
        title: "DEVICES"
        visible: all.length > 0

        readonly property var all: [
            ...(page.devices.mice ?? []).map(d => ({ name: d.name, icon: Touchpad.names.includes(d.name) ? "touchpad_mouse" : "mouse" })),
            ...(page.devices.touch ?? []).map(d => ({ name: d.name, icon: "touch_app" })),
            ...(page.devices.tablets ?? []).filter(d => d.name).map(d => ({ name: d.name, icon: "stylus" }))
        ].filter((d, i, list) => list.findIndex(o => o.name === d.name) === i)
        id: things

        Note {
            text: "Switch off what you do not want, such as a touchscreen or a TrackPoint that moves by itself."
        }
        Repeater {
            model: things.all

            RowLayout {
                id: thing
                required property var modelData
                Layout.fillWidth: true

                MaterialIcon {
                    text: thing.modelData.icon
                    color: Theme.overSurfaceVariant
                }
                OptionToggle {
                    label: thing.modelData.name.replace(/-/g, " ")
                    checked: HyprConf.devices[thing.modelData.name]?.enabled !== false
                    onToggled: v => {
                        const all = Object.assign({}, HyprConf.devices);
                        const mine = Object.assign({}, all[thing.modelData.name]);
                        if (v)
                            delete mine.enabled;
                        else
                            mine.enabled = false;
                        if (Object.keys(mine).length)
                            all[thing.modelData.name] = mine;
                        else
                            delete all[thing.modelData.name];
                        HyprConf.changeNow("devices", all);
                    }
                }
            }
        }
    }
}
