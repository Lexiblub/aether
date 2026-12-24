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

    property string kind: "volume"   // volume | mic | brightness | keyboard
    readonly property var shown: {
        switch (kind) {
        case "mic":
            return { icon: Audio.micMuted ? "mic_off" : "mic", text: Audio.micMuted ? "Microphone off" : "Microphone on" };
        case "brightness":
            return { icon: Icons.brightness(Brightness.value), value: Brightness.value };
        case "keyboard":
            return { icon: KeyboardLight.value > 0 ? "backlight_high" : "backlight_low", value: KeyboardLight.value };
        default:
            return { icon: Icons.volume(Audio.volume, Audio.muted), value: Audio.volume, muted: Audio.muted };
        }
    }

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
        if (Visibilities.controlcenter)
            return; // its sliders show the same
        kind = which;
        visible = true;
        hideTimer.restart();
    }

    Connections {
        target: Audio
        function onVolumeAdjusted(): void { win.show("volume"); }
        function onMicAdjusted(): void { win.show("mic"); }
    }

    Connections {
        target: Brightness
        function onAdjusted(): void { win.show("brightness"); }
    }

    Connections {
        target: KeyboardLight
        function onAdjusted(): void { win.show("keyboard"); }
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
                text: win.shown.icon
                color: Theme.primary
                fill: 1
            }

            // Track
            Rectangle {
                visible: !win.shown.text
                Layout.fillWidth: true
                implicitHeight: 8
                radius: Appearance.rounding.full
                color: Theme.surfaceContainerHighest

                Rectangle {
                    visible: (win.shown.value ?? 0) > 0
                    width: Math.max(parent.height, parent.width * Math.min(1, win.shown.value ?? 0))
                    height: parent.height
                    radius: parent.radius
                    color: win.shown.muted ? Theme.outline : Theme.primary

                    Behavior on width {
                        NumberAnimation { duration: Appearance.anim.fast }
                    }
                }
            }

            StyledText {
                Layout.fillWidth: !!win.shown.text
                text: win.shown.text ?? `${Math.round(win.shown.value * 100)}%`
                font.pixelSize: Appearance.font.small
                color: Theme.overSurfaceVariant
            }
        }
    }
}
