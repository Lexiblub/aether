import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

StyledRect {
    implicitHeight: 76
    radius: Appearance.rounding.large
    color: Theme.raised(Theme.surfaceContainerHigh)

    RowLayout {
        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.padding.large

        MaterialIcon {
            text: Weather.icon
            font.pixelSize: Appearance.font.huge
            color: Theme.primary
            fill: 1
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: Weather.loaded ? `${Math.round(Weather.temperature)}${Weather.unit} · ${Weather.description}` : "Loading..."
                font.weight: 600
                font.pixelSize: Appearance.font.large
            }
            StyledText {
                Layout.fillWidth: true
                text: Config.weather.locationName
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }

        ColumnLayout {
            spacing: 0
            visible: Weather.loaded

            StyledText {
                text: `💧 ${Math.round(Weather.humidity)}%`
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
            StyledText {
                text: `🌬 ${Math.round(Weather.wind)} km/h`
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }
    }
}
