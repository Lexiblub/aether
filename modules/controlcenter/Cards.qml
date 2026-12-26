import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

/** What is below the tiles, in the order that you chose. */
ColumnLayout {
    id: root

    property bool editing: false
    property string expanded: ""
    signal expand(string which)

    readonly property var names: ({ sliders: "Volume and brightness", battery: "Battery and power", media: "Music", weather: "Weather", stats: "Processor and memory", notifications: "Notifications" })
    readonly property var shown: Config.controlcenter.cards.filter(c => names[c])

    spacing: Appearance.padding.normal

    function placeOf(card: string): real {
        const item = list.itemAt(shown.indexOf(card));
        return item ? y + item.y : 0;
    }

    function move(card: string, by: int): void {
        const cards = shown.filter(c => c !== card);
        cards.splice(Math.max(0, shown.indexOf(card) + by), 0, card);
        Config.controlcenter.cards = cards;
    }

    Repeater {
        id: list
        model: ScriptModel {
            values: root.shown
        }

        ColumnLayout {
            id: card

            required property string modelData
            required property int index

            Layout.fillWidth: true
            visible: root.editing || (part.item?.useful ?? false)
            spacing: Appearance.padding.small

            RowLayout {
                visible: root.editing
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.names[card.modelData]
                }
                IconButton {
                    enabled: card.index > 0
                    icon: "arrow_upward"
                    iconSize: Appearance.font.large
                    onClicked: root.move(card.modelData, -1)
                }
                IconButton {
                    enabled: card.index < root.shown.length - 1
                    icon: "arrow_downward"
                    iconSize: Appearance.font.large
                    onClicked: root.move(card.modelData, 1)
                }
                IconButton {
                    icon: "close"
                    iconSize: Appearance.font.large
                    onClicked: Config.controlcenter.cards = root.shown.filter(c => c !== card.modelData)
                }
            }

            Loader {
                id: part
                Layout.fillWidth: true
                visible: !root.editing
                sourceComponent: ({ sliders: sliders, battery: battery, media: media, weather: weather, stats: stats, notifications: notifications })[card.modelData]
            }
        }
    }

    Flow {
        Layout.fillWidth: true
        visible: root.editing
        spacing: Appearance.padding.small

        Repeater {
            model: root.editing ? Object.keys(root.names).filter(c => !root.shown.includes(c)) : []

            TextButton {
                required property string modelData
                icon: "add"
                text: root.names[modelData]
                onClicked: Config.controlcenter.cards = [...root.shown, modelData]
            }
        }
    }

    Component {
        id: sliders

        ColumnLayout {
            readonly property bool useful: true

            spacing: Appearance.padding.normal

            RowLayout {
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                StyledSlider {
                    Layout.fillWidth: true
                    icon: Icons.volume(Audio.volume, Audio.muted)
                    to: Audio.loudest
                    value: Audio.volume
                    onMoved: Audio.setVolume(value)

                    // The symbol in it mutes
                    MouseArea {
                        width: 40
                        height: parent.height
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Audio.toggleMute()
                    }
                }
                IconButton {
                    icon: "tune"
                    iconSize: Appearance.font.large
                    active: root.expanded === "sound"
                    onClicked: root.expand("sound")
                    Hint {
                        text: "Speakers, microphones and the volume of each app"
                    }
                }
            }

            StyledSlider {
                Layout.fillWidth: true
                visible: Brightness.available
                icon: Icons.brightness(value)
                value: Brightness.value
                onMoved: Brightness.set(value)
            }

            StyledSlider {
                Layout.fillWidth: true
                visible: KeyboardLight.available
                icon: "backlight_high"
                value: KeyboardLight.value
                stepSize: KeyboardLight.stepSize
                snapMode: Slider.SnapAlways
                onMoved: KeyboardLight.set(value)
            }
        }
    }

    Component {
        id: battery

        ColumnLayout {
            readonly property bool useful: Battery.present || Power.available

            spacing: Appearance.padding.normal

            BatteryCard {
                Layout.fillWidth: true
                visible: Battery.present
                expanded: root.expanded === "battery"
                onClicked: root.expand("battery")
            }
            Loader {
                Layout.fillWidth: true
                visible: active
                active: root.expanded === "battery"
                sourceComponent: BatteryList {}
            }
            PowerProfileRow {
                Layout.fillWidth: true
                visible: Power.available
            }
        }
    }

    Component {
        id: media
        MediaCard {
            readonly property bool useful: Players.list.length > 0
        }
    }

    Component {
        id: weather
        WeatherCard {
            readonly property bool useful: Weather.ready
        }
    }

    Component {
        id: stats
        StatsRow {
            readonly property bool useful: true
        }
    }

    Component {
        id: notifications
        NotifList {
            readonly property bool useful: true
        }
    }
}
