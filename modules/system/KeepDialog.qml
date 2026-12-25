import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** "Can you see this?" after a change of the screens. No answer means no. */
Scope {
    id: root

    property int seconds: 15

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            if (--root.seconds <= 0)
                Screens.undo();
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData

            screen: modelData
            color: Theme.alpha("#000000", 0.4)
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "aether-keep"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            StyledRect {
                anchors.centerIn: parent
                width: 380
                height: column.implicitHeight + Appearance.padding.larger * 2
                radius: Appearance.rounding.large
                color: Theme.surface
                border.width: 1
                border.color: Theme.outlineVariant
                focus: true
                Keys.onReturnPressed: Screens.keep()
                Keys.onEscapePressed: Screens.undo()

                ColumnLayout {
                    id: column
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Appearance.padding.larger
                    spacing: Appearance.padding.normal

                    StyledText {
                        Layout.fillWidth: true
                        text: "Does this look right?"
                        font.pixelSize: Appearance.font.larger
                        font.weight: 600
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: `Without an answer, everything goes back in ${root.seconds} s.`
                        wrapMode: Text.Wrap
                        color: Theme.overSurfaceVariant
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: Appearance.padding.small

                        TextButton {
                            text: "Go back"
                            onClicked: Screens.undo()
                        }
                        TextButton {
                            kind: "filled"
                            text: "Keep it"
                            onClicked: Screens.keep()
                        }
                    }
                }
            }
        }
    }
}
