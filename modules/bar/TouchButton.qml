import qs.services

BarButton {
    shown: Tablet.on || ScreenKeyboard.open
    icon: "keyboard_alt"
    hint: "On-screen keyboard"
    onClicked: ScreenKeyboard.toggle()
    onRightClicked: Visibilities.open("settings", "touch")
}
