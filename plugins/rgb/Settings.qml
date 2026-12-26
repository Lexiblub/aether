import QtQuick
import QtQuick.Layouts
import qs.config
import qs.modules.settings
import qs.services
import qs.widgets

ColumnLayout {
    id: page
    readonly property var main: Plugins.mains.rgb

    spacing: Appearance.padding.normal

    OptionText {
        label: "Another command"
        value: Plugins.option("rgb", "command", "")
        placeholder: "Such as: my-lights --set {color}"
        onEdited: v => {
            Plugins.setOption("rgb", "command", v.trim());
            page.main.send();
        }
    }
    RowLayout {
        spacing: Appearance.padding.normal
        Rectangle {
            implicitWidth: 24
            implicitHeight: 24
            radius: 12
            color: page.main?.wanted ?? "transparent"
        }
        TextButton {
            text: "Try it"
            onClicked: page.main.send()
        }
        StyledText {
            Layout.fillWidth: true
            text: page.main?.problem ?? ""
            color: Theme.error
        }
    }
    Note {
        text: "OpenRGB needs to be allowed to reach the lights once. Its page openrgb.org tells how. It resets lights that you set to an effect there."
    }
}
