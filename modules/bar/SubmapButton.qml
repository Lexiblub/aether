import QtQuick
import qs.services

/** The name of the set of keys that is in use (a submap), if it is not the usual one. */
BarButton {
    id: root

    shown: Windows.submap !== ""
    filled: true
    icon: "keyboard_command_key"
    text: Windows.submap
    hint: `Your keys do something else: ${Windows.submap}`
    onClicked: Hypr.dispatch('hl.dsp.submap("reset")')

    // It can be on already, if the shell was restarted
    Component.onCompleted: Hypr.request("submap", text => Windows.submap = /^\s*(default)?\s*$/.test(text) ? "" : text.trim())
}
