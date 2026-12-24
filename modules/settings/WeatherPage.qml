import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "WEATHER"

        OptionToggle {
            label: "Enable weather"
            desc: "Off by default. Uses Open-Meteo — keyless, and only with the fixed location you set below (no IP geolocation)."
            checked: Config.weather.enabled
            onToggled: v => Config.weather.enabled = v
        }

        OptionToggle {
            label: "Fahrenheit"
            checked: Config.weather.fahrenheit
            onToggled: v => Config.weather.fahrenheit = v
        }
    }

    SettingsGroup {
        title: "LOCATION"

        StyledText {
            Layout.fillWidth: true
            text: Config.weather.locationName
                ? `Current: ${Config.weather.locationName} (${Config.weather.latitude}, ${Config.weather.longitude})`
                : "No location set"
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            StyledTextField {
                id: searchField
                Layout.fillWidth: true
                placeholderText: "Search city..."
                onAccepted: Weather.search(text)
            }
            IconButton {
                icon: "search"
                onClicked: Weather.search(searchField.text)
            }
        }

        Repeater {
            model: Weather.searchResults

            StyledRect {
                id: resRow

                required property var modelData

                Layout.fillWidth: true
                implicitHeight: 40
                radius: Appearance.rounding.normal
                color: "transparent"

                StateLayer {
                    onClicked: {
                        Config.weather.locationName = resRow.modelData.name;
                        Config.weather.latitude = resRow.modelData.latitude;
                        Config.weather.longitude = resRow.modelData.longitude;
                        Weather.searchResults = [];
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.normal

                    MaterialIcon {
                        text: "location_on"
                        font.pixelSize: Appearance.font.large
                        color: Theme.overSurfaceVariant
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: resRow.modelData.name
                    }
                }
            }
        }
    }
}
