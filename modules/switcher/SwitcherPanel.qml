import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** The windows to choose from while you hold Alt. */
PanelWindow {
    id: win

    readonly property int columns: Math.min(Switcher.list.length, Math.max(2, Math.floor((screen?.width ?? 1200) * 0.8 / 210)))

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aether-switcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    implicitWidth: grid.implicitWidth + Appearance.padding.large * 2
    implicitHeight: Math.min(grid.implicitHeight + Appearance.padding.large * 2, (screen?.height ?? 800) * 0.9)

    StyledRect {
        anchors.fill: parent
        color: Theme.panel(Theme.surface)
        radius: Appearance.rounding.large
        border.width: 1
        border.color: Theme.outlineVariant
        clip: true

        GridLayout {
            id: grid
            anchors.centerIn: parent
            columns: win.columns
            columnSpacing: Appearance.padding.small
            rowSpacing: Appearance.padding.small

            Repeater {
                model: Switcher.list

                StyledRect {
                    id: card

                    required property var modelData
                    required property int index
                    readonly property bool chosen: index === Switcher.index

                    implicitWidth: 200
                    implicitHeight: 150
                    color: chosen ? Theme.primaryContainer : "transparent"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Appearance.padding.small
                        spacing: 4

                        WindowPicture {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            handle: Config.windows.switcherPictures ? card.modelData.handle : null
                            icon: Windows.icon(card.modelData.app)
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Appearance.padding.small

                            AppIcon {
                                name: Windows.icon(card.modelData.app)
                                size: Appearance.font.large
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: card.modelData.title || card.modelData.app
                                font.pixelSize: Appearance.font.small
                                color: card.chosen ? Theme.overPrimaryContainer : Theme.overSurface
                            }
                            MaterialIcon {
                                visible: card.modelData.minimized
                                text: "minimize"
                                font.pixelSize: Appearance.font.normal
                                color: Theme.overSurfaceVariant
                            }
                        }
                    }

                    StateLayer {
                        onClicked: {
                            Switcher.index = card.index;
                            Switcher.finish();
                        }
                    }
                }
            }
        }
    }
}
