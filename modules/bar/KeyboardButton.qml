import QtQuick
import qs.services

BarButton {
    shown: KeyboardLayout.list.length > 1
    text: KeyboardLayout.code
    hint: KeyboardLayout.name
    onClicked: KeyboardLayout.next()
    onRightClicked: Visibilities.open("settings", "input")
}
