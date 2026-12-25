import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    FilePicker {
        id: picker
    }

    SettingsGroup {
        title: "NOW"

        Flow {
            Layout.fillWidth: true
            spacing: Appearance.padding.normal

            Repeater {
                model: Quickshell.screens

                ColumnLayout {
                    id: view
                    required property var modelData
                    readonly property string name: modelData.name

                    spacing: Appearance.padding.small

                    ClippingRectangle {
                        implicitWidth: 230
                        implicitHeight: 230 * view.modelData.height / view.modelData.width
                        radius: Appearance.rounding.normal
                        color: Theme.surfaceContainerHigh
                        Loader {
                            anchors.fill: parent
                            active: small.file === ""
                            sourceComponent: DrawnWallpaper {
                                kind: WallpaperSvc.drawingFor(view.name)
                            }
                        }
                        Image {
                            id: small
                            readonly property string file: WallpaperSvc.pictureFor(view.name)
                            anchors.fill: parent
                            source: file ? `file://${file.split("/").map(encodeURIComponent).join("/")}` : ""
                            sourceSize.width: 460
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                    RowLayout {
                        spacing: Appearance.padding.small
                        StyledText {
                            visible: Quickshell.screens.length > 1
                            text: Screens.label(view.modelData)
                            font.pixelSize: Appearance.font.small
                            color: Theme.overSurfaceVariant
                        }
                        TextButton {
                            visible: !!WallpaperSvc.own[view.name]
                            implicitHeight: 26
                            text: "Same as the others"
                            onClicked: WallpaperSvc.forget(view.name)
                        }
                    }
                }
            }
        }
        RowLayout {
            spacing: Appearance.padding.small
            TextButton {
                kind: "filled"
                icon: "wallpaper"
                text: "Choose a picture"
                onClicked: Visibilities.open("wallpaper", "pictures")
            }
            TextButton {
                icon: "shuffle"
                text: "Any other"
                onClicked: WallpaperSvc.random()
            }
        }
        OptionText {
            label: "Folder with your pictures"
            folder: true
            value: Config.wallpaper.directory
            onEdited: v => Config.wallpaper.directory = v
        }
        OptionChoice {
            label: "If it has another shape than the screen"
            options: ["crop", "fit", "stretch", "center", "tile"]
            names: ({ crop: "Fill the screen", fit: "Show all of it", stretch: "Stretch it", center: "In its own size", tile: "Repeat it" })
            current: Config.wallpaper.fit
            onSelected: v => Config.wallpaper.fit = v
        }
        OptionChoice {
            label: "How it changes"
            options: ["grow", "fade", "wipe", "slide", "none"]
            names: ({ grow: "Circle", fade: "Fade", wipe: "Wipe", slide: "Slide", none: "At once" })
            current: Config.wallpaper.change
            onSelected: v => Config.wallpaper.change = v
        }
        OptionSlider {
            label: "Darker"
            value: Config.wallpaper.dim
            from: 0; to: 0.8; stepSize: 0.05
            fmt: v => v > 0 ? `${Math.round(v * 100)}%` : "no"
            onMoved: v => Config.wallpaper.dim = Math.round(v * 100) / 100
        }
    }

    SettingsGroup {
        title: "ANOTHER ONE BY ITSELF"

        OptionChoice {
            label: "Change it"
            options: ["0", "10", "30", "60", "240", "1440"]
            names: ({ "0": "Never", "10": "Every 10 minutes", "30": "Every half hour", "60": "Every hour", "240": "Every 4 hours", "1440": "Every day" })
            current: `${Config.wallpaper.every}`
            onSelected: v => Config.wallpaper.every = parseInt(v)
        }
        OptionToggle {
            label: "In any order"
            checked: Config.wallpaper.random
            onToggled: v => Config.wallpaper.random = v
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.small
            OptionText {
                label: "Another one after sunset"
                placeholder: "A picture, or empty for none"
                value: Config.wallpaper.night
                onEdited: v => Config.wallpaper.night = v
            }
            IconButton {
                Layout.alignment: Qt.AlignBottom
                icon: "folder_open"
                onClicked: picker.choose("The picture for the night", [`Pictures (${WallpaperSvc.pictures.map(e => `*.${e}`).join(" ")})`], file => Config.wallpaper.night = Paths.shortenHome(file))
            }
        }
        OptionToggle {
            label: "Videos on battery, too"
            desc: "A video needs mpvpaper, and quite some power"
            checked: Config.wallpaper.videoOnBattery
            onToggled: v => Config.wallpaper.videoOnBattery = v
        }
    }

    SettingsGroup {
        title: "FROM THE WEB"

        Note {
            text: "Aether does not talk to any website by itself. With these you allow it to, and the website sees your address and what you search."
        }
        OptionToggle {
            label: "Look for pictures on Wallhaven and Bing"
            desc: "A new tab in the window for pictures"
            checked: Config.wallpaper.online
            onToggled: v => Config.wallpaper.online = v
        }
        OptionToggle {
            label: "Bing's picture of the day"
            desc: "Loads a new one every day"
            checked: Config.wallpaper.daily
            onToggled: v => Config.wallpaper.daily = v
        }
    }

    SettingsGroup {
        title: "ON THE DESKTOP"

        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: Config.desktop.widgets.length ? `Widgets: ${Config.desktop.widgets.map(w => Widgets.type(w.type)?.name ?? w.type).join(", ")}` : "No widgets yet"
                wrapMode: Text.Wrap
            }
            TextButton {
                icon: "widgets"
                text: "Arrange them"
                onClicked: {
                    Visibilities.close("settings");
                    Widgets.arranging = true;
                }
            }
        }
        OptionToggle {
            label: "Icons on the desktop"
            desc: "The files from your Desktop folder"
            checked: Config.desktop.icons
            onToggled: v => Config.desktop.icons = v
        }
    }
}
