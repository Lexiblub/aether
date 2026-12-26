import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.config
import qs.services
import qs.widgets
import "../../utils/Sun.js" as Sun

ColumnLayout {
    id: root

    // The next 24 hours
    readonly property var hours: {
        const now = Date.now() - 3600000;
        return Weather.hours.filter(h => h.at > now).slice(0, 25);
    }
    readonly property real low: Math.min(...hours.map(h => h.temp))
    readonly property real high: Math.max(...hours.map(h => h.temp))
    readonly property real span: Math.max(4, high - low)

    spacing: Appearance.padding.normal

    StyledText {
        visible: !Weather.loaded
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 60
        text: Weather.ready ? "Loading…" : "Choose a place in the settings first"
        color: Theme.overSurfaceVariant
    }

    RowLayout {
        Layout.fillWidth: true
        visible: Weather.loaded
        spacing: Appearance.padding.large

        MaterialIcon {
            text: Weather.icon
            font.pixelSize: 56
            fill: 1
            color: Theme.primary
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                text: `${Math.round(Weather.temperature)}${Weather.unit}`
                font.pixelSize: Appearance.font.huge
                font.weight: 600
            }
            StyledText {
                Layout.fillWidth: true
                text: `${Weather.description}, feels like ${Math.round(Weather.feels)}°`
                color: Theme.overSurfaceVariant
            }
            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: Weather.rainSoon
                color: Theme.primary
            }
        }
        ColumnLayout {
            spacing: 2

            component Fact: RowLayout {
                property alias icon: symbol.text
                property alias text: label.text
                spacing: Appearance.padding.small
                MaterialIcon {
                    id: symbol
                    font.pixelSize: Appearance.font.large
                    color: Theme.overSurfaceVariant
                }
                StyledText {
                    id: label
                    font.pixelSize: Appearance.font.small
                }
            }

            StyledText {
                text: Config.weather.locationName
                font.weight: 600
            }
            Fact {
                icon: "humidity_percentage"
                text: `${Math.round(Weather.humidity)}% humidity`
            }
            Fact {
                icon: "air"
                text: `${Math.round(Weather.wind)} km/h wind`
            }
            Fact {
                visible: Weather.days.length > 0
                icon: "wb_twilight"
                text: Weather.days.length ? `${Qt.formatTime(new Date(Weather.days[0].sunrise), "HH:mm")} – ${Qt.formatTime(new Date(Weather.days[0].sunset), "HH:mm")}` : ""
            }
            Fact {
                icon: "bedtime"
                text: Sun.moon(Date.now()).name
            }
        }
    }

    // ----- the air -----
    Flow {
        Layout.fillWidth: true
        visible: Weather.loaded && Weather.air !== null
        spacing: Appearance.padding.small

        component Pill: StyledRect {
            property alias icon: pillIcon.text
            property alias text: pillText.text
            property int level: 0       // 0 fine, 1 so-so, 2 bad
            property string hint

            implicitWidth: pillRow.implicitWidth + Appearance.padding.normal * 2
            implicitHeight: 28
            radius: Appearance.rounding.full
            color: level > 1 ? Theme.alpha(Theme.error, 0.18) : level > 0 ? Theme.secondaryContainer : Theme.raised(Theme.surfaceContainer)

            RowLayout {
                id: pillRow
                anchors.centerIn: parent
                spacing: 6
                MaterialIcon {
                    id: pillIcon
                    font.pixelSize: Appearance.font.normal
                    color: Theme.overSurfaceVariant
                }
                StyledText {
                    id: pillText
                    font.pixelSize: Appearance.font.small
                }
            }
            Hint { text: parent.hint }
        }

        Pill {
            icon: "airwave"
            text: `Air: ${Weather.airText.toLowerCase()}`
            level: Math.max(0, Weather.airLevel - 1)
            hint: `Index ${Weather.air?.index ?? 0} on the ${Weather.air?.europe ? "European" : "US"} scale, fine dust ${Math.round(Weather.air?.dust ?? 0)} µg/m³`
        }
        Pill {
            visible: Weather.isDay
            icon: "wb_sunny"
            text: `UV ${Weather.air?.uv ?? 0}, ${Weather.uvText}`
            level: (Weather.air?.uv ?? 0) >= 6 ? 2 : (Weather.air?.uv ?? 0) >= 3 ? 1 : 0
            hint: (Weather.air?.uv ?? 0) >= 3 ? "Sunscreen is a good idea" : "No sunscreen needed"
        }
        Repeater {
            model: Weather.air?.pollen ?? []

            Pill {
                required property var modelData
                icon: "grass"
                text: `${modelData.name[0].toUpperCase()}${modelData.name.slice(1)}: ${["", "a little", "medium", "a lot"][modelData.level]}`
                level: modelData.level - 1
                hint: "Pollen in the air"
            }
        }
    }

    // ----- the next 24 hours: temperature as a line, below it how likely rain is -----
    Item {
        id: plot

        readonly property real step: width / Math.max(1, root.hours.length)
        readonly property int hovered: mouse.containsMouse ? Math.max(0, Math.min(root.hours.length - 1, Math.floor(mouse.mouseX / step))) : -1
        readonly property var hour: root.hours[hovered] ?? null

        function yOf(temp: real): real {
            return 58 - (temp - root.low) / root.span * 40;
        }

        Layout.fillWidth: true
        visible: root.hours.length > 1
        implicitHeight: 138

        Shape {
            width: parent.width
            height: 64
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Theme.primary
                strokeWidth: 2
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathPolyline {
                    path: root.hours.map((h, i) => Qt.point((i + 0.5) * plot.step, plot.yOf(h.temp)))
                }
            }
        }

        Repeater {
            model: root.hours

            Item {
                id: slot

                required property var modelData
                required property int index
                readonly property bool named: index % 3 === 0

                x: index * plot.step
                width: plot.step
                height: plot.height

                StyledText {
                    // Only the warmest, the coldest and now
                    visible: slot.index === 0 || slot.modelData.temp === root.high && root.hours.findIndex(h => h.temp === root.high) === slot.index
                        || slot.modelData.temp === root.low && root.hours.findIndex(h => h.temp === root.low) === slot.index
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: plot.yOf(slot.modelData.temp) - 18
                    text: `${Math.round(slot.modelData.temp)}°`
                    font.pixelSize: Appearance.font.small
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 104 - height
                    width: Math.min(10, plot.step - 3)
                    height: slot.modelData.rain * 0.32
                    radius: 2
                    color: plot.hovered === slot.index ? Theme.secondary : Theme.alpha(Theme.secondary, 0.65)
                }
                StyledText {
                    visible: slot.named
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 108
                    text: Qt.formatTime(new Date(slot.modelData.at), "HH")
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
            }
        }

        Rectangle {
            y: 104
            width: parent.width
            height: 1
            color: Theme.outlineVariant
        }

        Rectangle {
            visible: plot.hour !== null
            x: (plot.hovered + 0.5) * plot.step
            width: 1
            height: 104
            color: Theme.outline
        }
        StyledRect {
            visible: plot.hour !== null
            x: Math.max(0, Math.min(plot.width - width, (plot.hovered + 0.5) * plot.step - width / 2))
            y: 124
            z: 2
            width: words.implicitWidth + 16
            height: 22
            radius: 6
            color: Theme.surfaceContainerHighest

            StyledText {
                id: words
                anchors.centerIn: parent
                text: plot.hour ? `${Qt.formatTime(new Date(plot.hour.at), "HH:mm")}   ${Math.round(plot.hour.temp)}°   ${Weather.codeInfo(plot.hour.code)[0]}   rain ${plot.hour.rain}%` : ""
                font.pixelSize: Appearance.font.small
            }
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
        }
    }

    StyledText {
        visible: plot.visible
        text: "Temperature, and how likely rain is"
        font.pixelSize: Appearance.font.small
        color: Theme.overSurfaceVariant
    }

    // ----- the next days -----
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: Weather.loaded
        spacing: Appearance.padding.small

        Repeater {
            model: Weather.days

            StyledRect {
                id: day

                required property var modelData
                required property int index

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.maximumHeight: 170
                color: Theme.raised(Theme.surfaceContainer)

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: day.index === 0 ? "Today" : Qt.locale().dayName(new Date(day.modelData.at).getUTCDay(), Locale.ShortFormat)
                        font.weight: 600
                    }
                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: Weather.iconFor(day.modelData.code, true)
                        fill: 1
                        color: Theme.primary
                    }
                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: `${Math.round(day.modelData.max)}°`
                    }
                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: `${Math.round(day.modelData.min)}°`
                        color: Theme.overSurfaceVariant
                    }
                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: `${day.modelData.rain}%`
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                }
            }
        }
    }
}
