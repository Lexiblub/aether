pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

/** The screens: what they can do, how they lie next to each other, and what a projector shows. */
Singleton {
    id: root

    property var all: []                // as Hyprland describes them, switched off ones too
    readonly property var laptop: all.find(m => isLaptop(m)) ?? null
    readonly property var others: all.filter(m => !isLaptop(m))

    function isLaptop(screen): bool {
        return /^(eDP|LVDS|DSI)/.test(screen?.name ?? "");
    }

    function label(screen): string {
        return isLaptop(screen) ? "Laptop" : screen?.model || screen?.name || "";
    }

    // For a projector or a second screen. Lasts until it is unplugged.
    property string mode: "extend"      // extend | mirror | laptop | second

    function refresh(done): void {
        Hypr.json("monitors all", list => {
            all = list;
            if (typeof done === "function")
                done();
        });
    }

    /** How Hyprland finds it again, also at another port. */
    function selector(screen): string {
        return screen.description ? `desc:${screen.description}` : screen.name;
    }

    /** What this screen is set to now, the way hl.monitor() wants it. */
    function spec(screen): var {
        const out = {
            mode: `${screen.width}x${screen.height}@${screen.refreshRate.toFixed(2)}`,
            position: `${screen.x}x${screen.y}`, scale: Math.round(screen.scale * 120) / 120, transform: screen.transform
        };
        if (screen.disabled)
            return { disabled: true };
        if (screen.mirrorOf && screen.mirrorOf !== "none")
            out.mirror = all.find(m => `${m.id}` === `${screen.mirrorOf}`)?.name ?? screen.mirrorOf;
        const own = HyprConf.monitors[selector(screen)];
        for (const key of ["vrr", "bitdepth", "cm"])
            if (own?.[key] !== undefined)
                out[key] = own[key];
        return out;
    }

    /** The scales that leave no blurry half pixels: 1, 1.25, 1.5... */
    function scales(width: int, height: int): list<real> {
        const out = [];
        for (let k = 60; k <= 360; k++)
            if (width * 120 % k === 0 && height * 120 % k === 0)
                out.push(k / 120);
        return out;
    }

    // ----- trying something out -----

    property var trial: null            // { name: spec } that is shown until you say that you can see it

    function attempt(specs): void {
        trial = specs;
        for (const name of Object.keys(specs))
            tell(name, specs[name]);
        refreshSoon.restart();
    }

    /** Until the config is read again. Hyprland keeps what was set before, so off and mirrored have to be taken back. */
    function tell(name: string, spec): void {
        Hypr.run(`hl.monitor(${Hypr.lua(Object.assign({ output: name, disabled: false, mirror: "" }, spec))})`, null);
    }

    function keep(): void {
        const saved = Object.assign({}, HyprConf.monitors);
        for (const name of Object.keys(trial)) {
            const screen = all.find(m => m.name === name);
            if (screen)
                saved[selector(screen)] = trial[name];
        }
        trial = null;
        HyprConf.change("monitors", saved);
        refreshSoon.restart();
    }

    function undo(): void {
        trial = null;
        Hypr.request("reload", () => refreshSoon.restart());
    }

    /** Back to what your own config says. */
    function reset(screen): void {
        const saved = Object.assign({}, HyprConf.monitors);
        delete saved[selector(screen)];
        HyprConf.changeNow("monitors", saved);
        refreshSoon.restart();
    }

    // ----- a projector -----

    function show(which: string): void {
        refresh(() => {
            const inside = laptop, outside = others[0];
            if (!inside || !outside)
                return;
            mode = which;
            if (which === "extend") {
                Hypr.request("reload", null);
            } else {
                const plain = { mode: "preferred", position: "auto", scale: "auto" };
                // First the one that stays: there must never be no screen at all
                if (which === "laptop") {
                    tell(inside.name, Object.assign({}, plain, { scale: inside.disabled ? "auto" : inside.scale }));
                    others.forEach(o => tell(o.name, { disabled: true }));
                } else if (which === "second") {
                    tell(outside.name, plain);
                    tell(inside.name, { disabled: true });
                } else {
                    tell(inside.name, Object.assign({}, plain, { scale: inside.disabled ? "auto" : inside.scale }));
                    others.forEach(o => tell(o.name, Object.assign({}, plain, { mirror: inside.name })));
                }
            }
            refreshSoon.restart();
        });
    }

    Timer {
        id: refreshSoon
        interval: 700
        onTriggered: root.refresh()
    }

    Connections {
        target: Hyprland
        enabled: root.mode !== "extend"

        function onRawEvent(event): void {
            if (event.name === "monitorremoved") {
                const name = event.data;
                root.refresh(() => {
                    if (root.all.some(m => m.name === name))
                        return;         // it is only switched off
                    // The projector is gone, so the laptop's own screen has to come back
                    root.mode = "extend";
                    Hypr.request("reload", () => refreshSoon.restart());
                });
            } else if (event.name === "configreloaded") {
                again.restart();
            }
        }
    }

    Timer {
        id: again
        interval: 300
        onTriggered: {
            if (root.mode !== "extend")
                root.show(root.mode);
        }
    }

    // ----- brightness of other screens, over their cable (DDC) -----

    property list<var> lights: []       // { bus, name, value: 0..1, most: what the screen calls 100 % }
    property bool canDim: true          // ddcutil is there

    function readLights(): void {
        if (others.length || !all.length)
            detector.running = true;
    }

    function dim(light, value: real): void {
        lights = lights.map(l => l.bus === light.bus ? Object.assign({}, l, { value }) : l);
        dimmer.todo = Object.assign({}, dimmer.todo, { [light.bus]: Math.round(value * light.most) });
        if (!dimmer.running)
            dimmer.next();
    }

    Process {
        id: dimmer
        property var todo: ({})
        function next(): void {
            const bus = Object.keys(todo)[0];
            if (!bus)
                return;
            command = ["ddcutil", "--bus", bus, "--noverify", "setvcp", "10", `${todo[bus]}`];
            const rest = Object.assign({}, todo);
            delete rest[bus];
            todo = rest;
            running = true;
        }
        onExited: next()        // a slider sends many values, the last one counts
    }

    Process {
        id: detector
        command: ["sh", "-c", `
            command -v ddcutil >/dev/null || { echo missing; exit; }
            ddcutil detect --brief 2>/dev/null | awk '/I2C bus:/ { sub(/.*i2c-/, ""); bus = $0 } /Monitor:/ { sub(/.*Monitor: */, ""); print bus "\\t" $0 }' |
                while IFS="$(printf '\\t')" read -r bus name; do
                    printf '%s\\t%s\\t%s\\n' "$bus" "$name" "$(ddcutil --bus "$bus" --brief getvcp 10 2>/dev/null | awk '{ print $4 "/" $5 }')"
                done`]
        stdout: StdioCollector {
            onStreamFinished: {
                root.canDim = !text.startsWith("missing");
                root.lights = !root.canDim ? [] : text.split("\n").filter(l => l).map(l => l.split("\t")).filter(f => /\d+\/\d+/.test(f[2])).map(f => {
                    const [now, most] = f[2].split("/").map(Number);
                    return { bus: f[0], name: f[1].split(":")[1] || f[1], value: now / (most || 100), most: most || 100 };
                });
            }
        }
    }
}
