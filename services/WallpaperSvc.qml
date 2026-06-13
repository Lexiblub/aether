pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.utils

/**
 * Wallpaper state + color scheme engine.
 * Presets are copied from themes/, dynamic schemes are generated from the
 * wallpaper with matugen. Everything lands in ~/.local/state/aether/scheme.json
 * which Theme watches — so colors propagate live through the whole shell.
 */
Singleton {
    id: root

    property string current: ""
    readonly property list<string> presets: [
        "catppuccin-mocha", "catppuccin-latte", "gruvbox-dark",
        "nord", "tokyonight", "rose-pine"
    ]

    function setWallpaper(path: string): void {
        if (!path)
            return;
        current = path;
        writeFile(Paths.wallpaperStateFile, path);
        if (Config.appearance.scheme === "dynamic")
            generateDynamic();
    }

    function random(): void {
        randomProc.running = true;
    }

    function setScheme(name: string): void {
        if (name === "dynamic") {
            Config.appearance.scheme = "dynamic";
            Config.save();
            generateDynamic();
            return;
        }
        // Defense in depth: preset names come over IPC; never let them become paths.
        if (!/^[a-z0-9-]+$/.test(name) || !presets.includes(name))
            return;
        Config.appearance.scheme = name;
        Config.save();
        copyProc.command = ["sh", "-c", 'umask 077; cp -- "$1" "$2"', "aether",
            `${Paths.themes}/${name}.json`, Paths.schemeFile];
        copyProc.running = true;
    }

    function generateDynamic(): void {
        if (!current)
            return;
        matugenProc.running = true;
    }

    function writeFile(path: string, content: string): void {
        Quickshell.execDetached(["sh", "-c", 'umask 077; printf %s "$1" > "$2"', "aether", content, path]);
    }

    FileView {
        path: Paths.wallpaperStateFile
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const t = text().trim();
            if (t && t !== root.current)
                root.current = t;
        }
    }

    Process {
        id: randomProc
        command: ["sh", "-c",
            'find "$1" -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) 2>/dev/null | shuf -n1',
            "aether", Paths.expandHome(Config.wallpaper.directory)]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim();
                if (f)
                    root.setWallpaper(f);
            }
        }
    }

    Process {
        id: copyProc
    }

    Process {
        id: matugenProc
        command: ["matugen", "image", root.current, "--json", "hex", "--dry-run"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    const flavor = Config.appearance.darkMode ? "dark" : "light";
                    const src = data.colors[flavor];
                    const roles = [
                        "primary", "on_primary", "primary_container", "on_primary_container",
                        "secondary", "on_secondary", "secondary_container", "on_secondary_container",
                        "tertiary", "on_tertiary", "error", "on_error",
                        "surface", "on_surface", "on_surface_variant",
                        "surface_container_low", "surface_container", "surface_container_high",
                        "surface_container_highest", "outline", "outline_variant"
                    ];
                    const out = { name: "dynamic", flavor };
                    for (const r of roles) {
                        const camel = r.replace(/_([a-z])/g, (_, ch) => ch.toUpperCase());
                        if (src[r])
                            out[camel] = src[r];
                    }
                    root.writeFile(Paths.schemeFile, JSON.stringify(out, null, 2));
                } catch (e) {
                    console.warn("aether: matugen output parse failed:", e);
                }
            }
        }
    }
}
