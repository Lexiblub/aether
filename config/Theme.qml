pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

/**
 * Active color scheme (Material 3 roles).
 * Backed by ~/.local/state/aether/scheme.json which is either a bundled preset
 * (copied by `aether scheme set <name>`) or generated from the wallpaper by
 * matugen (`aether scheme set dynamic` / wallpaper change). Hot-reloads.
 */
Singleton {
    id: root

    readonly property bool isDark: scheme.flavor !== "light"

    readonly property color primary: c(scheme.primary, "#c6a7f4")
    readonly property color onPrimary: c(scheme.onPrimary, "#2b1664")
    readonly property color primaryContainer: c(scheme.primaryContainer, "#473b85")
    readonly property color onPrimaryContainer: c(scheme.onPrimaryContainer, "#e6deff")
    readonly property color secondary: c(scheme.secondary, "#c9c3dc")
    readonly property color onSecondary: c(scheme.onSecondary, "#312e41")
    readonly property color secondaryContainer: c(scheme.secondaryContainer, "#484459")
    readonly property color onSecondaryContainer: c(scheme.onSecondaryContainer, "#e5dff9")
    readonly property color tertiary: c(scheme.tertiary, "#edb8cd")
    readonly property color onTertiary: c(scheme.onTertiary, "#482536")
    readonly property color error: c(scheme.error, "#ffb4ab")
    readonly property color onError: c(scheme.onError, "#690005")
    readonly property color surface: c(scheme.surface, "#141318")
    readonly property color onSurface: c(scheme.onSurface, "#e6e1e9")
    readonly property color onSurfaceVariant: c(scheme.onSurfaceVariant, "#c9c4d0")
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

    /** Surface with the configured panel opacity, for layer-shell panels. */
    function panel(col: color): color {
        return alpha(col, Config.appearance.panelOpacity);
    }

    property alias scheme: schemeAdapter

    FileView {
        path: Paths.schemeFile
        watchChanges: true
        onFileChanged: reload()

        adapter: JsonAdapter {
            id: schemeAdapter
            property string name: ""
            property string flavor: "dark"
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
        }
    }
}
