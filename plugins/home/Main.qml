import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

/** Asks Home Assistant when you look at it, and never in between. home.sh does it. */
Scope {
    id: root

    readonly property string address: {
        const said = Plugins.option("home", "address", "").trim().replace(/\/+$/, "");
        return !said || /^https?:\/\//.test(said) ? said : `http://${said}${said.includes(":") ? "" : ":8123"}`;
    }
    // { id, kind, name, state, room, light: 0..1, temperature, wanted, unit }
    property var things: []
    property string problem: ""
    readonly property bool looking: looker.running
    readonly property var favorites: Plugins.option("home", "favorites", [])        // [{ id, name }]
    readonly property bool shown: Visibilities.current === "home"
    readonly property bool watched: shown || (Visibilities.controlcenter && Tiles.shown.some(t => t.id.startsWith("home")))

    // The names, for the launcher and for the first moment
    StateFile {
        id: memory
        name: "home"
        value: ({ things: [], at: 0 })
        Component.onCompleted: root.things = root.read(value.things)
    }

    function read(list: var): var {
        return list.map(([id, name, state, room, light, temperature, wanted, unit]) => ({
            id, name, state, room, temperature, wanted, unit, kind: id.split(".")[0], light: light === null || light === undefined ? -1 : light / 255
        }));
    }
    function look(): void {
        if (address)
            looker.running = true;
    }

    onAddressChanged: soon.restart()
    Timer {
        id: soon
        interval: 1500
        onTriggered: root.look()
    }
    Timer {
        running: root.watched && root.address !== ""
        interval: 5000
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!caller.running && !waiting.running)
            root.look()
    }
    Connections {
        target: Visibilities
        function onLauncherChanged(): void {
            if (Visibilities.launcher && Date.now() - memory.value.at > 1800000 && Network.connected)
                root.look();
        }
    }

    Process {
        id: looker
        command: [Plugins.path("home", "home.sh"), "list", root.address]
        stdout: StdioCollector {
            id: answer
        }
        onExited: code => {
            root.problem = code === 0 ? "" : ({ 21: "It needs a key", 22: "Home Assistant refuses the key", 1: "That does not look like Home Assistant", 127: "It needs curl and jq" })[code] ?? "It does not answer";
            if (code !== 0)
                return;
            try {
                const list = JSON.parse(answer.text);
                root.things = root.read(list);
                if (Date.now() - memory.value.at > 600000)
                    memory.save({ things: list, at: Date.now() });
            } catch (e) {
                root.problem = "The answer makes no sense";
            }
        }
    }

    // ----- what they can do -----

    property var todo: []
    function call(service: string, data: var): void {
        todo = [...todo, [service, JSON.stringify(data)]];
        next();
    }
    function next(): void {
        if (caller.running || !todo.length)
            return;
        const [now, ...rest] = todo;
        todo = rest;
        caller.command = [Plugins.path("home", "home.sh"), "call", address, ...now];
        caller.running = true;
    }
    Process {
        id: caller
        onExited: code => {
            if (code !== 0)
                Indicator.say("home", code === 21 ? "Home Assistant needs a key" : code === 22 ? "Home Assistant refuses" : "Home Assistant does not answer");
            if (root.todo.length)
                root.next();
            else if (root.watched)
                waiting.restart();
        }
    }
    Timer {
        // Lamps need a moment until they say what they do
        id: waiting
        interval: 900
        onTriggered: root.look()
    }

    function change(id: string, changes: var): void {
        things = things.map(t => t.id === id ? Object.assign({}, t, changes) : t);
    }
    function isOn(thing: var): bool {
        return ["on", "open", "opening", "unlocked", "playing", "heat", "cool", "heat_cool", "auto", "cleaning"].includes(thing?.state ?? "");
    }
    /** What a click does. */
    function use(id: string): void {
        const thing = things.find(t => t.id === id), kind = id.split(".")[0], on = isOn(thing);
        const target = { entity_id: id };
        if (kind === "scene" || kind === "script") {
            call(`${kind}/turn_on`, target);
            Indicator.say(symbol({ kind }), thing?.name ?? "");
        } else if (kind === "lock") {
            call(on ? "lock/lock" : "lock/unlock", target);
        } else if (kind === "cover") {
            call("cover/toggle", target);
        } else if (kind === "media_player") {
            call("media_player/media_play_pause", target);
        } else if (kind === "vacuum") {
            call(on ? "vacuum/return_to_base" : "vacuum/start", target);
        } else if (kind === "climate") {
            call(on ? "climate/turn_off" : "climate/turn_on", target);
        } else if (kind !== "sensor") {
            call("homeassistant/toggle", target);
        }
        if (thing && ["light", "switch", "input_boolean", "fan"].includes(kind))
            change(id, { state: on ? "off" : "on" });
    }
    function dim(thing: var, light: real): void {
        change(thing.id, { light, state: light > 0 ? "on" : "off" });
        call("light/turn_on", { entity_id: thing.id, brightness_pct: Math.round(light * 100) });
    }
    function warm(thing: var, by: real): void {
        const wanted = Math.round(((thing.wanted ?? thing.temperature ?? 20) + by) * 2) / 2;
        change(thing.id, { wanted });
        todo = todo.filter(t => !(t[0] === "climate/set_temperature" && t[1].includes(`"${thing.id}"`)));
        call("climate/set_temperature", { entity_id: thing.id, temperature: wanted });
    }

    function symbol(thing: var): string {
        return ({ light: "lightbulb", switch: "toggle_on", input_boolean: "toggle_on", fan: "mode_fan", cover: "blinds", lock: isOn(thing) ? "lock_open" : "lock", climate: "thermostat", media_player: "speaker", vacuum: "vacuum", scene: "palette", script: "play_circle", sensor: thing.unit === "%" ? "humidity_percentage" : "device_thermostat" })[thing.kind] ?? "home";
    }
    function about(thing: var): string {
        if (thing.kind === "scene" || thing.kind === "script")
            return "";
        if (thing.state === "unavailable" || thing.state === "unknown")
            return "Not there";
        if (thing.kind === "sensor")
            return `${Math.round(parseFloat(thing.state) * 10) / 10} ${thing.unit}`;
        if (thing.kind === "climate")
            return [thing.temperature !== null ? `${thing.temperature}°` : "", isOn(thing) && thing.wanted ? `to ${thing.wanted}°` : isOn(thing) ? "" : "off"].filter(t => t).join(", ");
        if (thing.kind === "light" && isOn(thing) && thing.light >= 0)
            return `${Math.round(thing.light * 100)} %`;
        const words = thing.state.replace(/_/g, " ");
        return words[0].toUpperCase() + words.slice(1);
    }

    function favor(thing: var, on: bool): void {
        Plugins.setOption("home", "favorites", on ? [...favorites, { id: thing.id, name: thing.name }] : favorites.filter(f => f.id !== thing.id));
    }

    // ----- where to find it -----

    function results(text: string): var {
        if (text.length < 3 || !address)
            return [];
        return Plugins.rank(text, things.filter(t => t.kind !== "sensor" && !favorites.some(f => f.id === t.id)), t => [t.name, `${t.room} ${t.name}`]).filter(r => r.score > 560).slice(0, 6).map(r => ({
            key: `home:${r.item.id}`, name: r.item.name, desc: ["Home", r.item.room].filter(t => t).join("  ·  "), symbol: symbol(r.item), score: r.score - 60, run: () => use(r.item.id)
        }));
    }
    readonly property var actions: [
        { id: "home", name: "Home", desc: "Lights, scenes and heating", symbol: "home", words: "assistant smart lamps", run: () => Visibilities.toggle("home", "") },
        ...favorites.map(f => ({ id: `home-${f.id}`, name: f.name, desc: "Home", symbol: symbol({ kind: f.id.split(".")[0] }), run: () => use(f.id) }))
    ]
    readonly property var tiles: [
        { id: "home", name: "Home", icon: () => "home", sub: () => problem || `${things.filter(t => t.kind === "light" && isOn(t)).length || "No"} lights on`, on: () => things.some(t => t.kind === "light" && isOn(t)), run: () => Visibilities.open("home", "") },
        ...favorites.map(f => {
            const thing = () => things.find(t => t.id === f.id);
            return { id: `home-${f.id}`, name: f.name, icon: () => symbol(thing() ?? { kind: f.id.split(".")[0] }), sub: () => thing() ? about(thing()) : "", on: () => isOn(thing()), run: () => use(f.id) };
        })
    ]

    LazyLoader {
        active: root.shown
        HomePanel {
            main: root
        }
    }
}
