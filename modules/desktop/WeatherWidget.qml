import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

RowLayout {
    id: root
    property var entry: ({})
    spacing: Appearance.padding.normal

    MaterialIcon {
        text: Weather.loaded ? Weather.icon : "cloud_off"
        font.pixelSize: 64
        fill: 1
        color: Theme.primary
    }
    ColumnLayout {
        spacing: -2
        StyledText {
            text: Weather.loaded ? `${Math.round(Weather.temperature)}${Weather.unit}` : "–"
            font.pixelSize: 40
            font.weight: 700
        }
        StyledText {
            text: Weather.loaded ? Weather.description : "No weather yet"
            font.pixelSize: Appearance.font.large
        }
        StyledText {
            visible: Weather.days.length > 0
            text: Weather.days.length ? `${Math.round(Weather.days[0].max)}° / ${Math.round(Weather.days[0].min)}°   ${Weather.days[0].rain}% rain` : ""
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }
    }
    TapHandler {
        onTapped: Visibilities.open("dashboard", "weather")
    }
}
