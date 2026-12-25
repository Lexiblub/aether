import QtQuick
import qs.config
import qs.services

BarButton {
    icon: "asterisk"
    color: Theme.primary
    hint: "Launcher"
    onClicked: Visibilities.toggle(Tablet.on ? "apps" : "launcher", "")     // large icons for a finger
    onRightClicked: Visibilities.open("settings", "")
    onMiddleClicked: Visibilities.toggle("overview", "")
}
