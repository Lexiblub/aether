pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

/**
 * Active color scheme (Material 3 roles).
 * Backed by ~/.local/state/aether/scheme.json which is either a bundled preset
 * (copied by `aether scheme <name>`) or generated from the wallpaper by
 * matugen (`aether scheme dynamic` / wallpaper change). Hot-reloads.
 *
 * Material calls the colour for content on top of a surface "onSurface". QML
 * can't: `onSurface: ...` next to a `surface` property is compiled as a signal
 * handler, so the colour is silently never set and renders black. Hence
 * "overSurface" here. Theme files keep the standard Material names.
 */
Singleton {
    id: root

    readonly property bool isDark: scheme.flavor !== "light"

    readonly property color primary: c(scheme.primary, "#c6a7f4")
    readonly property color overPrimary: c(scheme.onPrimary, "#2b1664")
    readonly property color primaryContainer: c(scheme.primaryContainer, "#473b85")
    readonly property color overPrimaryContainer: c(scheme.onPrimaryContainer, "#e6deff")
    readonly property color secondary: c(scheme.secondary, "#c9c3dc")
    readonly property color overSecondary: c(scheme.onSecondary, "#312e41")
    readonly property color secondaryContainer: c(scheme.secondaryContainer, "#484459")
    readonly property color overSecondaryContainer: c(scheme.onSecondaryContainer, "#e5dff9")
    readonly property color tertiary: c(scheme.tertiary, "#edb8cd")
    readonly property color overTertiary: c(scheme.onTertiary, "#482536")
    readonly property color error: c(scheme.error, "#ffb4ab")
    readonly property color overError: c(scheme.onError, "#690005")
    readonly property color surface: c(scheme.surface, "#141318")
    readonly property color overSurface: c(scheme.onSurface, "#e6e1e9")
    readonly property color overSurfaceVariant: c(scheme.onSurfaceVariant, "#c9c4d0")
    readonly property color surfaceContainerLow: c(scheme.surfaceContainerLow, "#1c1b20")
    readonly property color surfaceContainer: c(scheme.surfaceContainer, "#211f26")
    readonly property color surfaceContainerHigh: c(scheme.surfaceContainerHigh, "#2b2930")
    readonly property color surfaceContainerHighest: c(scheme.surfaceContainerHighest, "#36343b")
    readonly property color outline: c(scheme.outline, "#938f99")
    readonly property color outlineVariant: c(scheme.outlineVariant, "#49454f")

    function c(value: string, fallback: string): color {
        return (value && value.length > 0) ? value : fallback;
    }

    function alpha(col: color, a: real): color {
        return Qt.rgba(col.r, col.g, col.b, a);
    }

    // Hyprland does not blur what is behind a panel right now. Then text would shine through (Modes.qml)
    property bool noBlur: false

    /** Surface with the configured panel opacity, for layer-shell panels. */
    function panel(col: color): color {
        const wanted = Config.appearance.panelOpacity;
        return alpha(col, noBlur && wanted > 0.6 ? Math.max(wanted, 0.96) : wanted);
    }

    /**
     * A tile or a field on a panel: one step lighter than the panel (darker in a light theme),
     * whatever shines through it. Where nothing shines through, this is exactly `col`.
     * `on` is what it lies on, if that is another tile and not the panel itself.
     */
    function raised(col: color, on: var): color {
        const from = on ?? surface;
        const step = (a, b) => b > a ? (b - a) / (1 - a) : (a - b) / Math.max(a, 0.01);
        const much = Math.min(1, 3 * Math.max(step(from.r, col.r), step(from.g, col.g), step(from.b, col.b)));
        const far = (a, b) => much > 0 ? Math.max(0, Math.min(1, a + (b - a) / much)) : b;
        return Qt.rgba(far(from.r, col.r), far(from.g, col.g), far(from.b, col.b), much);
    }

    property alias scheme: schemeAdapter

    property bool loaded: false
    property bool borrowed: false       // only for a while, from the cover of the music. Other apps keep their colors
    signal changed()

    FileView {
        path: Paths.schemeFile
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            // What a file does not mention would stay as the theme before had it
            try {
                const has = JSON.parse(text());
                for (const key of ["label", "pair", "recipe"])
                    if (!(key in has))
                        schemeAdapter[key] = "";
                if (!has.terminal)
                    schemeAdapter.terminal = [];
            } catch (e) {}
            root.loaded = true;
            root.changed();
        }
        onLoadFailed: root.loaded = true

        adapter: JsonAdapter {
            id: schemeAdapter
            property string name: ""
            property string label: ""
            property string flavor: "dark"
            property string pair: ""                // the light or dark one that belongs to it
            property string recipe: ""              // what matugen made it from, see Schemes
            property string primary
            property string onPrimary
            property string primaryContainer
            property string onPrimaryContainer
            property string secondary
            property string onSecondary
            property string secondaryContainer
            property string onSecondaryContainer
            property string tertiary
            property string onTertiary
            property string error
            property string onError
            property string surface
            property string onSurface
            property string onSurfaceVariant
            property string surfaceContainerLow
            property string surfaceContainer
            property string surfaceContainerHigh
            property string surfaceContainerHighest
            property string outline
            property string outlineVariant
            property list<string> terminal: []      // the 16 colors of a terminal, if the theme has its own
        }
    }
}
