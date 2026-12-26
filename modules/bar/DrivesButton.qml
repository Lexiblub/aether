import qs.config
import qs.services

BarButton {
    shown: Config.drives.watch && Drives.list.length > 0
    icon: "hard_drive"
    hint: Drives.list.map(d => d.name).join("\n") + "\nRight click: eject"
    onClicked: openPanel("controlcenter", "drives")
    onRightClicked: Drives.list.length === 1 ? Drives.eject(Drives.list[0]) : openPanel("controlcenter", "drives")
}
