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
        id: others
        title: "COLORS FOR OTHER APPS"
        Component.onCompleted: AppThemes.look()

        Note {
            text: "They follow every theme and wallpaper. The colors go into files of their own, and the config of the app gets a line that loads them. A copy of how it was before is kept next to it."
        }
        Repeater {
            model: AppThemes.all.filter(a => AppThemes.found.includes(a.id) || AppThemes.has(a.id))

            OptionToggle {
                required property var modelData
                label: modelData.name
                desc: modelData.desc
                checked: AppThemes.has(modelData.id)
                onToggled: v => AppThemes.set(modelData.id, v)
            }
        }
        OptionList {
            label: "Your own templates"
            items: Config.appearance.templates
            fields: [{ key: "from", placeholder: "Template, with {{primary}} in it" }, { key: "to", placeholder: "Write it to" }, { key: "run", placeholder: "Then run", part: 0.7 }]
            onEdited: list => Config.appearance.templates = list
        }
    }
}
