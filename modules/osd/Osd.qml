import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

PanelWindow {
    id: win

    property string kind: "volume"   // volume | brightness
    readonly property real value: kind === "volume" ? Audio.volume : Brightness.value
    readonly property string icon: kind === "volume"
        ? Icons.volume(Audio.volume, Audio.muted)
        : Icons.brightness(Brightness.value)

    visible: false
    color: "transparent"
    WlrLayershell.namespace: "aether-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: Math.round(screen.height * 0.08)
    implicitWidth: 320
    implicitHeight: 56

    function show(which: string): void {
        kind = which;
        visible = true;
        hideTimer.restart();
    }

    Connections {
        target: Audio
        function onVolumeAdjusted(): void { win.show("volume"); }
    }

    Connections {
        target: Brightness
        function onAdjusted(): void { win.show("brightness"); }
    }

    Timer {
        id: hideTimer
        interval: Config.osd.timeout
        onTriggered: win.visible = false
    }

    StyledRect {
        anchors.fill: parent
        color: Theme.panel(Theme.surfaceContainer)
        radius: Appearance.rounding.full
        border.width: 1
        border.color: Theme.outlineVariant

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Appearance.padding.large
            anchors.rightMargin: Appearance.padding.large
            spacing: Appearance.padding.normal

            MaterialIcon {
                text: win.icon
                color: Theme.primary
                fill: 1
            }

            // Track
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 8
                radius: Appearance.rounding.full
                color: Theme.surfaceContainerHighest

                Rectangle {
                    width: Math.max(parent.height, parent.width * Math.min(1, win.value))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.primary

                    Behavior on width {
                        NumberAnimation { duration: Appearance.anim.fast }
                    }
                }
            }

            StyledText {
                text: `${Math.round(win.value * 100)}%`
                font.pixelSize: Appearance.font.small
                color: Theme.onSurfaceVariant
            }
        }
    }
}
