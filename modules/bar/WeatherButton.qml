import QtQuick
import qs.services

BarButton {
    shown: Weather.ready && Weather.loaded
    icon: Weather.icon
    text: `${Math.round(Weather.temperature)}°`
    hint: Weather.description
    onClicked: openPanel("dashboard", "weather")
}
