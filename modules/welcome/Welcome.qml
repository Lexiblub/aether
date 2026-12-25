import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.modules.wallpaper
import qs.services
import qs.utils
import qs.widgets

/** The first start: a few choices, and the keys to begin with. The launcher finds it later, too. */
FloatingWindow {
    id: win

    title: "Welcome to Aether"
    implicitWidth: 860
    implicitHeight: 640
    color: Theme.surface
    visible: true
    onVisibleChanged: {
        if (!visible)
            finish();
    }

    readonly property var steps: [
        { title: "Welcome to Aether", text: "A few choices to begin with. You can change all of them later in the settings.", part: look },
        { title: "Your desktop", text: "Where things are.", part: desktop },
        { title: Battery.present ? "Your laptop" : "Your computer", text: "How it should behave.", part: laptop },
        { title: "Other apps and the internet", text: "All of this is off until you want it.", part: apps },
        { title: "Keys to begin with", text: "Everything else is in the launcher: just type what you want to do.", part: keys }
    ]
    property int step: 0

    function finish(): void {
        Quickshell.execDetached(["rm", "-f", Paths.firstStartFile]);
        Visibilities.close("welcome");
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Appearance.padding.larger
        spacing: Appearance.padding.large

        RowLayout {
            spacing: Appearance.padding.large

            Image {
                source: Qt.resolvedUrl("../../assets/logo.svg")
                sourceSize: Qt.size(52, 52)
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                StyledText {
                    text: win.steps[win.step].title
                    font.pixelSize: Appearance.font.larger * 1.2
                    font.weight: 700
                }
                StyledText {
                    Layout.fillWidth: true
                    text: win.steps[win.step].text
                    color: Theme.overSurfaceVariant
                }
            }
        }

        Flickable {
            id: area
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: page.item?.implicitHeight ?? 0
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            Loader {
                id: page
                width: area.width - 14
                sourceComponent: win.steps[win.step].part
                onLoaded: area.contentY = 0
            }
        }

        RowLayout {
            spacing: Appearance.padding.small

            Row {
                spacing: 6
                Repeater {
                    model: win.steps.length
                    Rectangle {
                        required property int index
                        width: win.step === index ? 22 : 8
                        height: 8
                        radius: 4
                        color: win.step === index ? Theme.primary : Theme.outlineVariant
                        Behavior on width {
                            Anim {}
                        }
                    }
                }
            }
            Item {
                Layout.fillWidth: true
            }
            TextButton {
                kind: "plain"
                text: win.step > 0 ? "Back" : "Skip"
                onClicked: win.step > 0 ? win.step-- : win.finish()
            }
            TextButton {
                kind: "filled"
                text: win.step < win.steps.length - 1 ? "Next" : "Done"
                onClicked: win.step < win.steps.length - 1 ? win.step++ : win.finish()
            }
        }
    }

    // ----- colors and the wallpaper -----

    Component {
        id: look

        ColumnLayout {
            id: looks

            property bool everything: false
            readonly property list<string> popular: ["catppuccin-mocha", "tokyonight", "gruvbox-dark", "nord", "rose-pine", "everforest-dark", "kanagawa", "dracula", "catppuccin-latte", "gruvbox-light", "rose-pine-dawn", "tokyonight-day"]
            readonly property var themes: {
                const place = t => popular.includes(t.name) ? popular.indexOf(t.name) : 99;
                return Schemes.all.filter(t => (t.flavor === "light") === !Theme.isDark).sort((a, b) => place(a) - place(b));
            }

            spacing: Appearance.padding.large
            Component.onCompleted: {
                Schemes.look();
                WallpaperSvc.look();
            }

            SettingsGroup {
                title: "COLORS"

                OptionChoice {
                    options: ["dark", "light"]
                    names: ({ dark: "Dark", light: "Light" })
                    current: Theme.isDark ? "dark" : "light"
                    onSelected: v => Schemes.setDark(v === "dark")
                }
                OptionToggle {
                    label: "Light by day, dark at night"
                    checked: Config.appearance.dayNight !== "off"
                    onToggled: v => Config.appearance.dayNight = v ? "times" : "off"
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: Appearance.padding.normal
                    Repeater {
                        model: looks.everything ? looks.themes : looks.themes.slice(0, 8)
                        ThemeCard {
                            required property var modelData
                            t: modelData
                            width: 176
                        }
                    }
                }
                TextButton {
                    visible: !looks.everything && looks.themes.length > 8
                    kind: "plain"
                    icon: "expand_more"
                    text: `${looks.themes.length - 8} more`
                    onClicked: looks.everything = true
                }
            }

            SettingsGroup {
                title: "WALLPAPER"

                Flow {
                    Layout.fillWidth: true
                    Repeater {
                        model: [...WallpaperSvc.drawings.map(d => `aether:${d.id}`), ...WallpaperSvc.all.slice(0, 15)]
                        Thumb {
                            required property string modelData
                            width: 188
                            height: 116
                            drawing: WallpaperSvc.drawingOf(modelData)
                            file: WallpaperSvc.pictureOf(modelData)
                            video: WallpaperSvc.isVideo(modelData)
                            caption: drawing ? WallpaperSvc.drawings.find(d => d.id === drawing).name : modelData.split("/").pop()
                            chosen: (WallpaperSvc.chosen || "aether:hills") === modelData
                            onClicked: WallpaperSvc.set(modelData, "")
                        }
                    }
                }
                OptionToggle {
                    visible: WallpaperSvc.current !== ""
                    label: "Take the colors from the picture"
                    checked: Schemes.current === "dynamic"
                    onToggled: v => Schemes.set(v ? "dynamic" : Theme.isDark ? "catppuccin-mocha" : "catppuccin-latte")
                }
                Note {
                    text: `More in ${Paths.shortenHome(WallpaperSvc.folder)}: put your pictures there, or choose another folder in the settings.`
                }
            }
        }
    }

    // ----- the bar, the dock and the corners -----

    Component {
        id: desktop

        ColumnLayout {
            spacing: Appearance.padding.large

            SettingsGroup {
                title: "THE BAR"

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Appearance.padding.large

                    Repeater {
                        model: ["left", "top", "bottom", "right"]

                        // A small screen with the bar on it
                        ColumnLayout {
                            id: choice
                            required property string modelData
                            readonly property bool active: Config.bar.position === modelData
                            readonly property bool upright: modelData === "left" || modelData === "right"
                            spacing: 6

                            Rectangle {
                                id: small
                                readonly property int gap: Config.bar.floating || Config.bar.islands ? 4 : 0
                                implicitWidth: 150
                                implicitHeight: 92
                                radius: Appearance.rounding.normal
                                color: Theme.surfaceContainerHigh
                                border.width: choice.active ? 3 : 1
                                border.color: choice.active ? Theme.primary : Theme.outlineVariant

                                Repeater {
                                    model: Config.bar.islands ? [0, 0.38, 0.72] : [0]
                                    Rectangle {
                                        required property real modelData
                                        readonly property real length: (choice.upright ? small.height : small.width) - 8 - small.gap * 2
                                        readonly property real along: 4 + small.gap + length * modelData
                                        width: choice.upright ? 11 : Config.bar.islands ? length * 0.28 : length
                                        height: choice.upright ? Config.bar.islands ? length * 0.28 : length : 11
                                        x: choice.modelData === "left" ? 4 + small.gap : choice.modelData === "right" ? small.width - width - 4 - small.gap : along
                                        y: choice.modelData === "top" ? 4 + small.gap : choice.modelData === "bottom" ? small.height - height - 4 - small.gap : along
                                        radius: small.gap ? 5 : 3
                                        color: Theme.primary
                                    }
                                }
                                StateLayer {
                                    onClicked: Config.bar.position = choice.modelData
                                }
                            }
                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: ({ left: "Left", top: "Top", bottom: "Bottom", right: "Right" })[choice.modelData]
                                font.pixelSize: Appearance.font.small
                                color: choice.active ? Theme.primary : Theme.overSurfaceVariant
                            }
                        }
                    }
                }
                OptionChoice {
                    options: ["edge", "floating", "islands"]
                    names: ({ edge: "At the edge", floating: "Floating", islands: "Three islands" })
                    current: Config.bar.islands ? "islands" : Config.bar.floating ? "floating" : "edge"
                    onSelected: v => {
                        Config.bar.islands = v === "islands";
                        Config.bar.floating = v === "floating";
                    }
                }
                OptionToggle {
                    label: "Hide it until the pointer touches the edge"
                    checked: Config.bar.hide === "always"
                    onToggled: v => Config.bar.hide = v ? "always" : "never"
                }
            }

            SettingsGroup {
                title: "MORE"

                OptionToggle {
                    label: "A dock with your apps"
                    desc: "At the bottom, or at the side if the bar is there"
                    checked: Config.dock.enabled
                    onToggled: v => {
                        if (v && Config.bar.position === "bottom")
                            Config.dock.position = "left";
                        Config.dock.enabled = v;
                    }
                }
                OptionToggle {
                    label: "Files on the desktop"
                    desc: "What is in the folder Desktop"
                    checked: Config.desktop.icons
                    onToggled: v => Config.desktop.icons = v
                }
                OptionToggle {
                    label: "All workspaces when the pointer goes to the top left corner"
                    checked: Config.corners.topLeft === "overview"
                    onToggled: v => Config.corners.topLeft = v ? "overview" : ""
                }
                OptionToggle {
                    label: "Round corners of the screen"
                    checked: Config.appearance.screenCorners > 0
                    onToggled: v => Config.appearance.screenCorners = v ? 18 : 0
                }
                OptionToggle {
                    label: "The Super key alone opens the launcher"
                    desc: "Super + Space always does"
                    checked: Config.launcher.superKey
                    onToggled: v => {
                        Config.launcher.superKey = v;
                        HyprConf.readAgain();
                    }
                }
            }
        }
    }

    // ----- battery, touchpad and screen -----

    Component {
        id: laptop

        ColumnLayout {
            spacing: Appearance.padding.large
            Component.onCompleted: Battery.lookForLimit()

            SettingsGroup {
                title: "BATTERY"
                visible: Battery.present

                OptionToggle {
                    label: "Save power on battery"
                    checked: Config.power.saverOnBattery
                    onToggled: v => Config.power.saverOnBattery = v
                }
                OptionToggle {
                    visible: Battery.canLimit
                    label: "Stop charging early"
                    desc: `At about ${Battery.limitAt}%, so the battery stays healthy for longer`
                    checked: Battery.limited
                    onToggled: v => Battery.setLimit(v)
                }
            }

            SettingsGroup {
                title: "SCREEN"

                OptionSlider {
                    label: "Lock it when nobody is there"
                    value: Config.power.lockAfter
                    from: 0; to: 60; stepSize: 1
                    fmt: v => v > 0 ? `after ${Math.round(v)} min` : "never"
                    onMoved: v => Config.power.lockAfter = Math.round(v)
                }
                OptionToggle {
                    label: "Warmer colors in the evening"
                    desc: "Night light, from 8 in the evening to 7 in the morning"
                    checked: Config.nightLight.when !== "off"
                    onToggled: v => Config.nightLight.when = v ? "times" : "off"
                }
            }

            SettingsGroup {
                title: "TOUCHPAD AND TOUCH"

                HyprToggle {
                    path: "input.touchpad.tap_to_click"
                    label: "Tap to click"
                }
                HyprToggle {
                    path: "input.touchpad.natural_scroll"
                    label: "Fingers move the page"
                    desc: "As on a phone"
                }
                HyprToggle {
                    path: "input.touchpad.disable_while_typing"
                    label: "Off while you type"
                }
                Note {
                    text: "Three fingers sideways go to the next workspace, three up show all of them. A touchscreen gets a keyboard on the screen when you fold the laptop."
                }
            }
        }
    }

    // ----- what reaches out of the shell -----

    Component {
        id: apps

        ColumnLayout {
            spacing: Appearance.padding.large
            Component.onCompleted: AppThemes.look()

            SettingsGroup {
                title: "THE SAME COLORS IN OTHER APPS"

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
                Note {
                    text: "This adds a line to the config of the app. A copy of how it was is kept next to it."
                }
            }

            SettingsGroup {
                title: "FROM THE INTERNET"

                OptionToggle {
                    label: "Weather"
                    desc: Config.weather.locationName ? `For ${Config.weather.locationName}, from Open-Meteo` : "From Open-Meteo. You choose the place in the settings"
                    checked: Config.weather.enabled
                    onToggled: v => {
                        Config.weather.enabled = v;
                        if (v && !Config.weather.locationName)
                            Visibilities.open("settings", "weather");
                    }
                }
                OptionToggle {
                    label: "Look for updates"
                    desc: "Every few hours, and the news of Arch before you update"
                    checked: Config.updates.check
                    onToggled: v => Config.updates.check = v
                }
                OptionToggle {
                    label: "More wallpapers"
                    desc: "From Wallhaven and Bing, when you look for some"
                    checked: Config.wallpaper.online
                    onToggled: v => Config.wallpaper.online = v
                }
                OptionToggle {
                    label: "Lyrics"
                    desc: "From LRCLIB, when you open the music panel"
                    checked: Config.media.lyrics
                    onToggled: v => Config.media.lyrics = v
                }
            }
        }
    }

    // ----- keys -----

    Component {
        id: keys

        ColumnLayout {
            id: list
            spacing: Appearance.padding.large

            // The most useful ones, if they do something right now
            readonly property list<string> useful: ["Launcher", "Control center", "Calendar, to-do, timers and notes", "Settings", "Show all keys", "All workspaces at once", "Terminal", "Close the window", "Go to this workspace", "Take the window to this workspace",
                "What to do with this window", "Move the window", "Resize the window", "Next window", "Clipboard history", "Screenshot of a part or a window", "Lock the screen", "Power menu"]
            property var rows: []
            Component.onCompleted: Hypr.json("binds", binds => {
                const all = KeyNames.list(binds);
                rows = useful.map(u => all.find(k => k.what === u)).filter(k => k);
            })

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Appearance.padding.larger
                rowSpacing: Appearance.padding.small

                Repeater {
                    model: list.rows

                    RowLayout {
                        id: row
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        spacing: Appearance.padding.normal

                        StyledRect {
                            implicitWidth: said.implicitWidth + Appearance.padding.normal * 2
                            implicitHeight: 30
                            radius: Appearance.rounding.small
                            color: Theme.surfaceContainerHigh
                            StyledText {
                                id: said
                                anchors.centerIn: parent
                                text: row.modelData.keys
                                font.pixelSize: Appearance.font.small
                                font.weight: 600
                                color: Theme.primary
                            }
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: row.modelData.what
                        }
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: Appearance.padding.small
                TextButton {
                    icon: "settings"
                    text: "All settings"
                    onClicked: Visibilities.open("settings", "")
                }
                TextButton {
                    icon: "extension"
                    text: "Extensions"
                    onClicked: Visibilities.open("settings", "extensions")
                }
                TextButton {
                    icon: "download"
                    text: "More that it can do"
                    onClicked: Visibilities.open("settings", "system")
                }
                TextButton {
                    icon: "stethoscope"
                    text: "Check if something is missing"
                    onClicked: Apps.terminal([`${Paths.data}/bin/aether`, "doctor"], true)
                }
            }
            Note {
                text: "This window is in the launcher as Welcome. Your settings can be saved in a file, on the page System."
            }
        }
    }
}
