import QtQuick
import qs.config
import qs.services

BarButton {
    icon: "asterisk"
    color: Theme.primary
    hint: "Launcher"
    onClicked: Visibilities.toggle("launcher", "")
    onRightClicked: Visibilities.open("settings", "")
    onMiddleClicked: Visibilities.toggle("overview", "")
}
