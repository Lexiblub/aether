import QtQuick
import qs.config
import qs.services

BarButton {
    icon: "power_settings_new"
    color: Theme.error
    hint: "Lock, sleep, shut down"
    onClicked: Visibilities.toggle("session", "")
    onRightClicked: Visibilities.locked = true
}
