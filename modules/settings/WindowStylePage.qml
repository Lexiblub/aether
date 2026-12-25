import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

/** How windows look and move. All of this is Hyprland's own work, Aether only changes its options. */
ColumnLayout {
    id: page
    spacing: Appearance.padding.large

    readonly property int glass: HyprConf.current["decoration.blur.variant"] ?? 0

    SettingsGroup {
        title: "SHAPE"

        HyprSlider {
            path: "general.gaps_in"
            label: "Space between windows"
            from: 0; to: 40
            fmt: v => `${Math.round(v)}px`
        }
        HyprSlider {
            path: "general.gaps_out"
            label: "Space at the edges of the screen"
            from: 0; to: 80
            fmt: v => `${Math.round(v)}px`
        }
        HyprSlider {
            path: "decoration.rounding"
            label: "Round corners"
            from: 0; to: 40
            fmt: v => `${Math.round(v)}px`
        }
        HyprSlider {
            path: "decoration.rounding_power"
            label: "Shape of the corners"
            from: 2; to: 6; stepSize: 0.5
            fmt: v => v <= 2 ? "circle" : v < 4 ? "softer" : "like a phone"
        }
        HyprSlider {
            path: "general.border_size"
            label: "Border"
            from: 0; to: 10
            fmt: v => v > 0 ? `${Math.round(v)}px` : "none"
        }
        OptionToggle {
            label: "Border in the colors of the theme"
            desc: "Changes with every theme and wallpaper"
            checked: AppThemes.has("hyprland")
            onToggled: v => AppThemes.set("hyprland", v)
        }
    }

    SettingsGroup {
        title: "GLASS"

        HyprToggle {
            path: "decoration.blur.enabled"
            label: "Blur what is behind windows that let light through"
        }
        HyprChoice {
            path: "decoration.blur.variant"
            label: "Kind of glass"
            desc: "The moving ones keep the graphics chip busy, which costs battery"
            values: [0, 1, 8, 6, 10, 2, 4, 3, 9, 7, 5]
            names: ["Plain", "Frosted", "Acrylic", "Prism", "Haze", "Ripples on a click", "Water", "Rain drops", "Northern lights", "Hot air", "Fluid in a jar"]
        }
        HyprSlider {
            path: "decoration.blur.size"
            label: "How blurry"
            from: 1; to: 20
        }
        HyprSlider {
            path: "decoration.blur.passes"
            label: "How smooth"
            from: 1; to: 5
        }
        HyprSlider {
            path: "decoration.blur.vibrancy"
            label: "Colorful"
            from: 0; to: 1; stepSize: 0.01
            fmt: v => `${Math.round(v * 100)}%`
        }
        HyprSlider {
            path: "decoration.blur.noise"
            label: "Grain"
            from: 0; to: 0.2; stepSize: 0.005
            fmt: v => `${Math.round(v * 500)}%`
        }
        HyprToggle {
            path: "decoration.blur.popups"
            label: "Also behind menus"
        }
        HyprSlider {
            path: "decoration.active_opacity"
            label: "The window in use lets light through"
            from: 0.4; to: 1; stepSize: 0.01
            fmt: v => v >= 1 ? "no" : `${Math.round((1 - v) * 100)}%`
        }
        HyprSlider {
            path: "decoration.inactive_opacity"
            label: "The others let light through"
            from: 0.3; to: 1; stepSize: 0.01
            fmt: v => v >= 1 ? "no" : `${Math.round((1 - v) * 100)}%`
        }
    }

    SettingsGroup {
        title: "LIGHT AND SHADOW"

        HyprToggle {
            path: "decoration.shadow.enabled"
            label: "Shadows"
        }
        HyprSlider {
            path: "decoration.shadow.range"
            label: "Size of the shadows"
            from: 1; to: 60
            fmt: v => `${Math.round(v)}px`
        }
        HyprToggle {
            path: "decoration.glow.enabled"
            label: "Glow at the inner edge"
        }
        HyprToggle {
            path: "decoration.dim_inactive"
            label: "Darken the windows that you are not using"
        }
        HyprSlider {
            path: "decoration.dim_strength"
            label: "How dark"
            from: 0.05; to: 0.9; stepSize: 0.05
            fmt: v => `${Math.round(v * 100)}%`
        }
    }

    SettingsGroup {
        title: "MOVEMENT"

        OptionChoice {
            label: "Style of the animations"
            options: AnimationStyles.all.map(s => s.id)
            names: AnimationStyles.all.reduce((all, s) => Object.assign(all, { [s.id]: s.name }), {})
            current: HyprConf.animations
            onSelected: v => HyprConf.changeNow("animations", v)
        }
        HyprToggle {
            path: "decoration.wobble.enabled"
            label: "Wobbly windows"
            desc: "Like jelly, while you move them"
        }
        HyprSlider {
            path: "decoration.wobble.intensity"
            label: "How wobbly"
            from: 0.05; to: 1; stepSize: 0.05
            fmt: v => `${Math.round(v * 100)}%`
        }
        HyprToggle {
            path: "decoration.motion_blur.enabled"
            label: "Blur windows while they move"
        }
        HyprToggle {
            path: "misc.animate_manual_resizes"
            label: "Animate while you resize by hand"
        }
    }

    SettingsGroup {
        title: "ARRANGING"

        HyprChoice {
            path: "general.layout"
            label: "Layout for new workspaces"
            desc: "Super + Shift + Space changes it for one workspace"
            values: Windows.layouts
            names: Windows.layouts.map(l => Windows.layoutNames[l])
        }
        HyprChoice {
            path: "dwindle.force_split"
            label: "A new window appears"
            values: [0, 1, 2]
            names: ["Where the pointer is", "Left or above", "Right or below"]
        }
        HyprToggle {
            path: "general.resize_on_border"
            label: "Resize windows by dragging their edges"
        }
        HyprToggle {
            path: "general.snap.enabled"
            label: "Floating windows snap to edges"
        }
        HyprToggle {
            path: "misc.focus_on_activate"
            label: "Go to a window that asks for attention"
            desc: "Such as the browser when you open a link elsewhere"
        }
        HyprToggle {
            path: "misc.enable_swallow"
            label: "Terminals hide while a program started from them is open"
            desc: "Name your terminal in swallow_regex, under Everything in Hyprland"
        }
        HyprToggle {
            path: "binds.workspace_back_and_forth"
            label: "The key of the current workspace goes back to the last one"
        }
        HyprToggle {
            path: "animations.workspace_wraparound"
            label: "After the last workspace comes the first one"
        }
    }
}
