import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** Wipe the keyboard, the touchpad and the screen without doing anything by accident. */
Variants {
    id: root

    property int seconds: 60         // seconds
    property real held: 0           // how long Esc is down, 0 to 1

    model: Quickshell.screens

    property Timer clock: Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            if (--root.seconds <= 0)
                Modes.cleaning = false;
        }
    }
    property Timer holder: Timer {
        interval: 50
        repeat: true
        onTriggered: {
            root.held += 0.025;     // two seconds
            if (root.held >= 1)
                Modes.cleaning = false;
        }
    }

    PanelWindow {
        id: win
        required property var modelData

        screen: modelData
        color: Theme.surface
        WlrLayershell.namespace: "aether-cleaning"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // The keys that Hyprland and Aether know go nowhere, too
        ShortcutInhibitor {
            window: win
            enabled: true
        }

        MouseArea {
            // Takes every click and touch
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            hoverEnabled: true
            cursorShape: Qt.BlankCursor
            onWheel: event => event.accepted = true
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Appearance.padding.large
            focus: true

            Keys.onPressed: event => {
                event.accepted = true;
                if (event.key === Qt.Key_Escape && !event.isAutoRepeat)
                    root.holder.start();
            }
            Keys.onReleased: event => {
                event.accepted = true;
                if (event.key === Qt.Key_Escape && !event.isAutoRepeat) {
                    root.holder.stop();
                    root.held = 0;
                }
            }

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: "cleaning_services"
                font.pixelSize: 72
                color: Theme.primary
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: "Wipe away"
                font.pixelSize: Appearance.font.huge
                font.weight: 600
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                text: `Keys, touchpad and screen do nothing for ${root.seconds} s.\nHold Esc for two seconds to stop earlier.`
                color: Theme.overSurfaceVariant
            }
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 240
                implicitHeight: 6
                radius: 3
                color: Theme.surfaceContainerHighest

                Rectangle {
                    width: parent.width * (root.held || root.seconds / 60)
                    height: parent.height
                    radius: 3
                    color: root.held ? Theme.tertiary : Theme.primary
                }
            }
        }
    }
}
