import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** An icon for every window of this workspace, and for the ones that you put away. */
BarItem {
    id: root

    readonly property var windows: Hyprland.toplevels.values.filter(t => t.workspace?.id === Hyprland.focusedWorkspace?.id || t.workspace?.name === Windows.hiddenPlace)

    shown: windows.length > 0

    GridLayout {
        columns: root.vertical ? 1 : -1
        rows: root.vertical ? -1 : 1
        columnSpacing: 2
        rowSpacing: 2

        Repeater {
            model: ScriptModel {
                values: root.windows
            }

            BarButton {
                id: button

                required property var modelData
                readonly property string address: `0x${modelData.address}`
                readonly property bool away: modelData.workspace?.name === Windows.hiddenPlace

                vertical: root.vertical
                implicitWidth: 30
                implicitHeight: 30
                filled: modelData.activated
                hint: modelData.title
                onClicked: {
                    if (modelData.activated)
                        return Windows.minimize(address);
                    if (away)
                        Windows.act(address, "move", { workspace: Windows.here() });
                    Hypr.dispatch(`hl.dsp.focus({ window = "address:${address}" })`);
                }
                onMiddleClicked: Windows.close(address)

                AppIcon {
                    anchors.centerIn: parent
                    name: Windows.icon(button.modelData.wayland?.appId ?? "")
                    size: Appearance.font.larger
                    opacity: button.away ? 0.45 : 1
                }
            }
        }
    }
}
