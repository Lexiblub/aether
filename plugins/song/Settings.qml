import QtQuick.Layouts
import qs.modules.settings
import qs.services

ColumnLayout {
    OptionText {
        label: "Listen to"
        placeholder: "Empty: the microphone"
        value: Plugins.option("song", "device", "")
        onEdited: v => Plugins.setOption("song", "device", v.trim())
    }
    Note {
        text: "To listen to what plays on this laptop, enter the monitor of your speakers. This lists all names: songrec recognize --list-devices"
    }
}
