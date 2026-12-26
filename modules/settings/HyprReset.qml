import qs.config
import qs.services
import qs.widgets

/** Goes back to what your own Hyprland config says. Only there if the app changed it. */
IconButton {
    required property string path

    visible: HyprConf.isSet(path)
    implicitHeight: 28
    icon: "undo"
    iconSize: Appearance.font.normal
    onClicked: HyprConf.reset(path)

    Hint {
        text: "Back to what your own hyprland.lua says"
    }
}
