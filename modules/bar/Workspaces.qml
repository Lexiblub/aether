import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

GridLayout {
    id: root

    property bool vertical: true
    readonly property int activeId: Hyprland.focusedWorkspace?.id ?? 1

    columns: vertical ? 1 : -1
    rows: vertical ? -1 : 1
    columnSpacing: Appearance.padding.small
    rowSpacing: Appearance.padding.small

    Repeater {
        // Always show the current one, even past the configured number
        model: Math.max(Config.bar.workspaceCount, root.activeId)

        StyledRect {
            id: pill

            required property int index
            readonly property int wsId: index + 1
            readonly property bool active: root.activeId === wsId
            readonly property bool occupied: Hyprland.workspaces.values.some(w => w.id === pill.wsId)

            Layout.alignment: Qt.AlignCenter
            implicitWidth: root.vertical ? 10 : (active ? 28 : 10)
            implicitHeight: root.vertical ? (active ? 28 : 10) : 10
            radius: Appearance.rounding.full
            color: active ? Theme.primary : occupied ? Theme.overSurfaceVariant : Theme.outlineVariant

            Behavior on implicitWidth {
                NumberAnimation {
                    duration: Appearance.anim.fast
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standard
                }
            }
            Behavior on implicitHeight {
                NumberAnimation {
                    duration: Appearance.anim.fast
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.anim.standard
                }
            }

            StateLayer {
                onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${pill.wsId} })`)
            }
        }
    }
}
