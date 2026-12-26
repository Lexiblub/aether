import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    readonly property list<string> symbols: ["work", "school", "nightlight", "co_present", "menu_book", "flight", "home", "movie", "sports_esports", "self_improvement", "code", "headphones", "bedtime", "train", "group", "tune"]
    readonly property var examples: [
        { name: "Work", symbol: "work", does: { quiet: true, volume: 20 }, when: { days: [1, 2, 3, 4, 5], from: "09:00", to: "17:00" } },
        { name: "Presentation", symbol: "co_present", does: { quiet: true, awake: true, night: false, volume: 50 }, when: {} },
        { name: "Evening", symbol: "bedtime", does: { dark: true, night: true, brightness: 30 }, when: { from: "21:00", to: "06:00" } },
        { name: "Reading", symbol: "menu_book", does: { quiet: true, gray: true, bar: true }, when: {} },
        { name: "On the road", symbol: "train", does: { power: "power-saver", bluetooth: false, brightness: 40 }, when: {} }
    ]

    function change(index: int, changes): void {
        Config.modes.list = OwnModes.list.map((m, i) => i === index ? Object.assign({}, m, changes) : m);
    }

    /** Sets one thing in 'does' or 'when'. */
    function put(index: int, where: string, key: string, value): void {
        change(index, { [where]: Object.assign({}, OwnModes.list[index][where], { [key]: value }) });
    }

    function take(index: int, where: string, ...keys): void {
        const next = Object.assign({}, OwnModes.list[index][where]);
        for (const key of keys)
            delete next[key];
        change(index, { [where]: next });
    }

    function add(mode): void {
        // Two with the same name could not be told apart
        let name = mode.name;
        for (let i = 2; OwnModes.list.some(m => m.name === name); i++)
            name = `${mode.name} ${i}`;
        Config.modes.list = [...OwnModes.list, Object.assign({}, mode, { name })];
    }

    ContextMenu {
        id: menu
        side: Edges.Bottom
    }

    SettingsGroup {
        title: "YOUR MODES"

        Note {
            text: "A mode changes several things at once, and puts them back when it ends. Start it from the control center, the launcher or with a key, or let it start by itself."
        }
        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            TextButton {
                kind: "filled"
                icon: "add"
                text: "New mode"
                onClicked: page.add({ name: "New mode", symbol: "tune", does: {}, when: {} })
            }
            Repeater {
                model: page.examples.filter(e => !OwnModes.list.some(m => m.name === e.name))

                TextButton {
                    required property var modelData
                    icon: modelData.symbol
                    text: modelData.name
                    onClicked: page.add(modelData)
                }
            }
        }
    }

    Repeater {
        model: OwnModes.list.length

        SettingsGroup {
            id: group
            required property int index
            readonly property var mode: OwnModes.list[index] ?? ({})
            readonly property var does: mode.does ?? ({})
            readonly property var when: mode.when ?? ({})
            readonly property bool on: OwnModes.active !== "" && OwnModes.active === mode.name
            title: (mode.name ?? "").toUpperCase()

            // Something with a button at its end that takes it out
            component Line: RowLayout {
                default property alias content: place.data
                signal removed()
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                ColumnLayout {
                    id: place
                    Layout.fillWidth: true
                }
                IconButton {
                    Layout.alignment: Qt.AlignVCenter
                    icon: "close"
                    iconSize: Appearance.font.normal
                    onClicked: parent.removed()
                }
            }
            component Heading: StyledText {
                Layout.topMargin: Appearance.padding.small
                font.pixelSize: Appearance.font.small
                font.weight: 600
                color: Theme.primary
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                IconButton {
                    id: face
                    icon: group.mode.symbol || "tune"
                    active: group.on
                    onClicked: menu.opened ? menu.close() : menu.open(face, page.symbols.map(s => ({ name: s.replace(/_/g, " "), symbol: s, checked: s === group.mode.symbol, run: () => page.change(group.index, { symbol: s }) })))
                }
                StyledTextField {
                    Layout.fillWidth: true
                    text: group.mode.name ?? ""
                    placeholderText: "Name"
                    onEditingFinished: {
                        const name = text.trim();
                        if (name && name !== group.mode.name && !OwnModes.list.some(m => m.name === name))
                            page.change(group.index, { name });
                        else
                            text = group.mode.name ?? "";
                    }
                }
                TextButton {
                    kind: group.on ? "filled" : "tonal"
                    icon: group.on ? "stop" : "play_arrow"
                    text: group.on ? "End it" : "Try it"
                    onClicked: OwnModes.toggle(group.mode.name)
                }
                IconButton {
                    icon: "delete"
                    onClicked: Config.modes.list = OwnModes.list.filter((m, i) => i !== group.index)
                }
            }

            Heading {
                text: "What it does"
            }
            Repeater {
                model: ScriptModel {
                    values: OwnModes.parts.filter(p => group.does[p.id] !== undefined).map(p => p.id)
                }

                Line {
                    id: line
                    required property string modelData
                    readonly property var part: OwnModes.parts.find(p => p.id === modelData)
                    readonly property var value: group.does[modelData]
                    onRemoved: page.take(group.index, "does", modelData)

                    OptionToggle {
                        visible: line.part.kind === "switch"
                        label: line.part.name
                        desc: line.value === true ? "On" : "Off"
                        checked: line.value === true
                        onToggled: v => page.put(group.index, "does", line.modelData, v)
                    }
                    OptionSlider {
                        visible: line.part.kind === "percent"
                        label: line.part.name
                        value: typeof line.value === "number" ? line.value : 0
                        from: 0; to: 100; stepSize: 5
                        fmt: v => `${Math.round(v)}%`
                        onMoved: v => page.put(group.index, "does", line.modelData, Math.round(v))
                    }
                    OptionChoice {
                        visible: line.part.kind === "choice"
                        label: line.part.name
                        options: line.part.options ?? []
                        names: line.part.names ?? ({})
                        current: `${line.value ?? ""}`
                        onSelected: v => page.put(group.index, "does", line.modelData, v)
                    }
                    OptionText {
                        visible: line.part.kind === "text"
                        label: line.part.name
                        placeholder: line.part.placeholder ?? ""
                        value: `${line.value ?? ""}`
                        onEdited: v => page.put(group.index, "does", line.modelData, v)
                    }
                }
            }
            TextButton {
                id: more
                kind: "plain"
                icon: "add"
                text: "Something that it changes"
                onClicked: menu.opened ? menu.close() : menu.open(more, OwnModes.parts.filter(p => group.does[p.id] === undefined && (!p.when || p.when())).map(p => ({
                    name: p.name, run: () => page.put(group.index, "does", p.id, ({ switch: true, percent: 50, choice: p.options?.[0], text: "" })[p.kind])
                })))
            }

            Heading {
                text: "When it starts by itself"
            }
            StyledText {
                visible: Object.keys(group.when).length === 0
                text: "Only when you start it"
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
            Line {
                visible: group.when.from !== undefined
                onRemoved: page.take(group.index, "when", "from", "to")

                RowLayout {
                    StyledText {
                        Layout.fillWidth: true
                        text: "From"
                    }
                    StyledTextField {
                        Layout.preferredWidth: 80
                        text: group.when.from ?? ""
                        placeholderText: "09:00"
                        onEditingFinished: page.put(group.index, "when", "from", text.trim() || "09:00")
                    }
                    StyledText {
                        text: "to"
                    }
                    StyledTextField {
                        Layout.preferredWidth: 80
                        text: group.when.to ?? ""
                        placeholderText: "17:00"
                        onEditingFinished: page.put(group.index, "when", "to", text.trim() || "17:00")
                    }
                }
            }
            Line {
                visible: group.when.days !== undefined
                onRemoved: page.take(group.index, "when", "days")

                RowLayout {
                    spacing: Appearance.padding.small
                    StyledText {
                        Layout.fillWidth: true
                        text: "On"
                    }
                    Repeater {
                        model: 7

                        TextButton {
                            required property int index
                            readonly property int day: (index + Config.agenda.weekStart) % 7
                            readonly property var days: group.when.days ?? []
                            implicitHeight: 30
                            kind: days.includes(day) ? "filled" : "plain"
                            text: Qt.locale().dayName(day, Locale.ShortFormat)
                            onClicked: page.put(group.index, "when", "days", days.includes(day) ? days.filter(d => d !== day) : [...days, day].sort())
                        }
                    }
                }
            }
            Line {
                visible: group.when.wifi !== undefined
                onRemoved: page.take(group.index, "when", "wifi")

                OptionSelect {
                    label: "In this Wi-Fi network"
                    entries: [...new Set([Network.ssid, ...Network.saved.map(n => n.name), group.when.wifi ?? ""])].filter(n => n).map(n => ({ name: n, value: n }))
                    current: group.when.wifi ?? ""
                    onSelected: v => page.put(group.index, "when", "wifi", v)
                }
            }
            Line {
                visible: group.when.screens !== undefined
                onRemoved: page.take(group.index, "when", "screens")

                StyledText {
                    text: "While another screen is connected"
                }
            }
            Line {
                visible: group.when.plugged !== undefined
                onRemoved: page.take(group.index, "when", "plugged")

                OptionChoice {
                    label: "Charger"
                    options: ["in", "out"]
                    names: ({ in: "While it is plugged in", out: "On battery" })
                    current: group.when.plugged ?? ""
                    onSelected: v => page.put(group.index, "when", "plugged", v)
                }
            }
            Line {
                visible: group.when.app !== undefined
                onRemoved: page.take(group.index, "when", "app")

                OptionSelect {
                    label: "While this app is open"
                    entries: Apps.all.map(a => ({ name: a.name, value: a.id }))
                    current: group.when.app ?? ""
                    shown: Apps.all.find(a => a.id === current)?.name ?? (current || "Choose one")
                    onSelected: v => page.put(group.index, "when", "app", v)
                }
            }
            TextButton {
                id: another
                kind: "plain"
                icon: "add"
                text: "When it should start"
                onClicked: menu.opened ? menu.close() : menu.open(another, OwnModes.conditions.filter(c => group.when[c.id === "time" ? "from" : c.id] === undefined).map(c => ({
                    name: c.name, run: () => page.change(group.index, { when: Object.assign({}, group.when, ({
                        time: { from: "09:00", to: "17:00" }, days: { days: [1, 2, 3, 4, 5] }, wifi: { wifi: Network.ssid }, screens: { screens: true }, plugged: { plugged: "out" }, app: { app: "" }
                    })[c.id]) })
                })))
            }
        }
    }
}
