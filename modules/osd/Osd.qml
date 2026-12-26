import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

PanelWindow {
    id: win

    readonly property var shown: Indicator.what

    color: "transparent"
    WlrLayershell.namespace: "aether-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: Math.round((screen?.height ?? 800) * 0.08)
    implicitWidth: 320
    implicitHeight: 56
    mask: Region {}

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
                text: win.shown.icon ?? ""
                color: Theme.primary
                fill: 1
            }
            Rectangle {
                visible: !!win.shown.swatch
                implicitWidth: 26
                implicitHeight: 26
                radius: 13
                color: win.shown.swatch ?? "transparent"
                border.width: 1
                border.color: Theme.outline
            }

            // Track
            Rectangle {
                visible: !win.shown.text
                Layout.fillWidth: true
                implicitHeight: 8
                radius: Appearance.rounding.full
                color: Theme.raised(Theme.surfaceContainerHighest, Theme.surfaceContainer)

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
