import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "COLOR SCHEME"

        OptionChoice {
            label: "Scheme — 'dynamic' generates Material You colors from your wallpaper"
            options: ["dynamic", ...WallpaperSvc.presets]
            current: Config.appearance.scheme
            onSelected: v => WallpaperSvc.setScheme(v)
        }

        OptionToggle {
            label: "Dark mode"
            desc: "Used when generating dynamic schemes"
            checked: Config.appearance.darkMode
            onToggled: v => {
                Config.appearance.darkMode = v;
                if (Config.appearance.scheme === "dynamic")
                    WallpaperSvc.generateDynamic();
            }
        }

        RowLayout {
            spacing: Appearance.padding.small

            StyledRect {
                implicitWidth: wpText.implicitWidth + Appearance.padding.larger * 2
                implicitHeight: 36
                radius: Appearance.rounding.full
                color: Theme.secondaryContainer

                StyledText {
                    id: wpText
                    anchors.centerIn: parent
                    text: "🎲 Random wallpaper"
                    color: Theme.overSecondaryContainer
                    font.pixelSize: Appearance.font.small
                }
                StateLayer {
                    onClicked: WallpaperSvc.random()
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: WallpaperSvc.current || "No wallpaper set"
                elide: Text.ElideMiddle
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }

        OptionText {
            label: "Wallpaper directory"
            value: Config.wallpaper.directory
            onEdited: v => Config.wallpaper.directory = v
        }
    }

    SettingsGroup {
        title: "SHAPE & MOTION"

        OptionSlider {
            label: "Corner rounding"
            value: Config.appearance.rounding
            from: 0; to: 2; stepSize: 0.1
            fmt: v => `${v.toFixed(1)}×`
            onMoved: v => Config.appearance.rounding = v
        }

        OptionSlider {
            label: "Spacing"
            value: Config.appearance.spacing
            from: 0.5; to: 2; stepSize: 0.1
            fmt: v => `${v.toFixed(1)}×`
            onMoved: v => Config.appearance.spacing = v
        }

        OptionSlider {
            label: "Animation speed (0 disables)"
            value: Config.appearance.animationSpeed
            from: 0; to: 2; stepSize: 0.1
            fmt: v => v === 0 ? "off" : `${v.toFixed(1)}×`
            onMoved: v => Config.appearance.animationSpeed = v
        }

        OptionSlider {
            label: "Panel opacity"
            value: Config.appearance.panelOpacity
            from: 0.4; to: 1
            onMoved: v => Config.appearance.panelOpacity = v
        }
    }

    SettingsGroup {
        title: "FONTS"

        OptionSlider {
            label: "Font scale"
            value: Config.appearance.fontScale
            from: 0.8; to: 1.4; stepSize: 0.05
            fmt: v => `${Math.round(v * 100)}%`
            onMoved: v => Config.appearance.fontScale = v
        }

        OptionText {
            label: "Interface font"
            value: Config.appearance.fontFamily
            onEdited: v => Config.appearance.fontFamily = v
        }

        OptionText {
            label: "Monospace font"
            value: Config.appearance.monoFontFamily
            onEdited: v => Config.appearance.monoFontFamily = v
        }
    }
}
