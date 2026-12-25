pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * Color schemes. A theme is a file from themes/ or from ~/.config/aether/themes/. "dynamic"
 * makes one from the wallpaper and "color" from a color that you like, both with matugen.
 * Everything lands in ~/.local/state/aether/scheme.json, which Theme watches, so the whole
 * shell changes at once.
 */
Singleton {
    id: root

    readonly property string current: Config.appearance.scheme
    readonly property bool made: current === "dynamic" || current === "color"
    property var all: []          // the themes, with their colors. Loaded by look()
    readonly property var styles: ({
        "tonal-spot": "Calm", vibrant: "Vibrant", expressive: "Playful", "fruit-salad": "Fruit salad", rainbow: "Rainbow", content: "Like the picture", fidelity: "True to the color", neutral: "Quiet", monochrome: "Gray"
    })

    function look(): void {
        if (!all.length)
            reader.running = true;
    }

    /** A theme by its name, "dynamic" or "color". */
    function set(name: string): void {
        if (!fits(name))
            return;
        Config.appearance.partner = "";
        Config.appearance.darkMode = Theme.isDark;      // stay as you are
        use(name);
    }

    /** Names come from other programs, too. They must not become paths. */
    function fits(name: string): bool {
        return /^[A-Za-z0-9_-][A-Za-z0-9._-]*$/.test(name);
    }

    function use(name: string): void {
        if (!fits(name))
            return;
        if (name === "dynamic" || name === "color") {
            Config.appearance.scheme = name;
            return;
        }
        copy.name = name;
        copy.command = ["sh", "-c", 'umask 077; for d in "$2" "$3"; do [ -f "$d/$1.json" ] && exec cp -- "$d/$1.json" "$4"; done; exit 1', "sh", name, `${Paths.config}/themes`, Paths.themes, Paths.schemeFile];
        copy.running = true;
    }

    // ----- light and dark -----

    function toggleDark(): void {
        setDark(!Theme.isDark);
    }

    function setDark(on: bool): void {
        if (on === Theme.isDark && (!made || on === Config.appearance.darkMode))
            return;
        Config.appearance.darkMode = on;
        if (made)
            return;
        const next = Config.appearance.partner || Theme.scheme.pair;
        if (!next)
            return;
        // So that Dracula comes back after a day in One Light
        Config.appearance.partner = current;
        use(next);
    }

    // What the time of day asks for, once it is known. If you switch by hand, that counts until it changes
    readonly property string plan: !Theme.loaded || Config.appearance.dayNight === "off" || Config.appearance.dayNight === "sun" && !Daytime.place ? "" : Daytime.night(Config.appearance.dayNight) ? "dark" : "light"
    onPlanChanged: {
        if (plan)
            setDark(plan === "dark");
    }

    // ----- made from a picture or a color -----

    /** A picture that gives the colors for a while, such as the cover of the music. "" = as always. */
    property string instead: ""
    onInsteadChanged: Theme.borrowed = instead !== ""
    readonly property string note: instead ? "The colors come from the cover of the music right now. Your choice counts again when it stops." : ""

    // What the colors are made from. If the file with the colors was made from something else,
    // they are made again: after another wallpaper, another style, or a change in config.json
    readonly property string source: instead || (current === "color" ? Config.appearance.color : current === "dynamic" ? WallpaperSvc.current : "")
    readonly property bool dark: made ? Config.appearance.darkMode : Theme.isDark
    readonly property string recipe: source ? [Config.appearance.style, Config.appearance.contrast.toFixed(2), dark ? "dark" : "light", source].join(" ") : ""
    readonly property bool stale: Theme.loaded && recipe !== "" && recipe !== Theme.scheme.recipe
    onRecipeChanged: soon.restart()
    onStaleChanged: soon.restart()

    // A theme from a file does not have to be made, only to come back
    readonly property bool leftover: Theme.loaded && !source && Theme.scheme.recipe !== ""
    onLeftoverChanged: {
        if (leftover)
            use(current);
    }

    Timer {
        id: soon
        interval: 60
        onTriggered: {
            if (root.stale)
                root.generate();
        }
    }

    function generate(): void {
        if (!source)
            return;
        if (maker.running) {
            maker.again = true;
            return;
        }
        maker.recipe = recipe;
        const from = current === "color" && !instead ? ["color", "hex", source] : ["image", source, "--source-color-index", "0"];     // 0 is the main color of the picture
        maker.command = ["matugen", ...from, "--type", `scheme-${Config.appearance.style}`, "--contrast", Config.appearance.contrast.toFixed(2), "--json", "hex", "--dry-run"];
        maker.running = true;
    }

    Process {
        id: maker
        property bool again: false
        property string recipe
        onExited: code => {
            if (code !== 0)
                console.warn("aether: matugen failed:", errors.text);
            if (again) {
                again = false;
                root.generate();
            }
        }
        stderr: StdioCollector {
            id: errors
        }
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || maker.again)
                    return;
                try {
                    const colors = JSON.parse(text).colors;
                    const flavor = root.dark ? "dark" : "light";
                    const out = { name: root.current, flavor, recipe: maker.recipe };
                    for (const role of ["primary", "on_primary", "primary_container", "on_primary_container", "secondary", "on_secondary", "secondary_container", "on_secondary_container",
                        "tertiary", "on_tertiary", "error", "on_error", "surface", "on_surface", "on_surface_variant", "surface_container_low", "surface_container",
                        "surface_container_high", "surface_container_highest", "outline", "outline_variant"])
                        if (colors[role])
                            out[role.replace(/_([a-z])/g, (_, c) => c.toUpperCase())] = colors[role][flavor].color;
                    Quickshell.execDetached(["sh", "-c", 'umask 077; printf %s "$1" > "$2.new" && mv "$2.new" "$2"', "sh", JSON.stringify(out, null, 2), Paths.schemeFile]);
                } catch (e) {
                    console.warn("aether: matugen said something else than expected:", e);
                }
            }
        }
    }

    Process {
        id: copy
        property string name
        onExited: code => {
            if (code === 0)
                Config.appearance.scheme = name;
            else
                console.warn("aether: there is no theme", name);
        }
    }

    Process {
        // All themes in one go, yours first
        id: reader
        command: ["sh", "-c", 'for f in "$1"/*.json "$2"/*.json; do [ -f "$f" ] && { printf "%s\\t" "${f##*/}"; tr -d "\\n" <"$f"; echo; }; done', "sh", `${Paths.config}/themes`, Paths.themes]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = new Set(), list = [];
                for (const line of text.split("\n")) {
                    const at = line.indexOf("\t"), name = line.slice(0, at).replace(/\.json$/, "");
                    if (at < 0 || seen.has(name))
                        continue;
                    try {
                        list.push(Object.assign({ label: name }, JSON.parse(line.slice(at + 1)), { name }));
                        seen.add(name);
                    } catch (e) {
                        console.warn("aether: cannot read the theme", name);
                    }
                }
                root.all = list.sort((a, b) => a.label.localeCompare(b.label));
            }
        }
    }
}
