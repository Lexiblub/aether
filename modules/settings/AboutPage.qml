import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "ABOUT"

        RowLayout {
            spacing: Appearance.padding.large

            MaterialIcon {
                text: "asterisk"
                color: Theme.primary
                font.pixelSize: 48
            }

            ColumnLayout {
                spacing: 0

                StyledText {
                    text: "Aether"
                    font.pixelSize: Appearance.font.larger
                    font.weight: 700
                }
                StyledText {
                    text: "A fluid, secure, endlessly customizable shell for Hyprland"
                    color: Theme.overSurfaceVariant
                    font.pixelSize: Appearance.font.small
                }
                StyledText {
                    text: "v0.1.0 · MIT · github.com/Lexiblub/aether"
                    color: Theme.outline
                    font.pixelSize: Appearance.font.small
                }
            }
        }

        component LinkRow: RowLayout {
            id: linkRow

            property string icon: "link"
            property string label: ""
            property string url: ""

            Layout.fillWidth: true
            spacing: Appearance.padding.normal

            MaterialIcon {
                text: linkRow.icon
                font.pixelSize: Appearance.font.large
                color: Theme.primary
            }
            StyledText {
                Layout.fillWidth: true
                text: linkRow.label
            }
            StyledRect {
                implicitWidth: openText.implicitWidth + Appearance.padding.large * 2
                implicitHeight: 30
                radius: Appearance.rounding.full
                color: Theme.surfaceContainerHigh

                StyledText {
                    id: openText
                    anchors.centerIn: parent
                    text: "Open"
                    font.pixelSize: Appearance.font.small
                    color: Theme.overSurfaceVariant
                }
                StateLayer {
                    onClicked: Qt.openUrlExternally(linkRow.url)
                }
            }
        }

        LinkRow { icon: "code"; label: "Source & issues"; url: "https://github.com/Lexiblub/aether" }
        LinkRow { icon: "shield"; label: "Security policy / report a vulnerability"; url: "https://github.com/Lexiblub/aether/security/advisories/new" }
        LinkRow { icon: "keyboard"; label: "Keys and gestures"; url: "https://github.com/Lexiblub/aether/blob/main/docs/KEYBINDS.md" }
        LinkRow { icon: "menu_book"; label: "Every option of config.json"; url: "https://github.com/Lexiblub/aether/blob/main/docs/CONFIGURING.md" }
        LinkRow { icon: "extension"; label: "Make an extension or a bar button"; url: "https://github.com/Lexiblub/aether/blob/main/docs/EXTENDING.md" }
    }

    SettingsGroup {
        title: "CREDITS"

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
            text: "Built on Quickshell by outfoxxed. Inspired by Caelestia (caelestia-dots), Ambxst (Axenide), DankMaterialShell, dots-hyprland, Noctalia, HyprPanel, HyDE, Omarchy, pyprland and Vicinae. Dynamic colors by matugen. Thank you to all of them — Aether exists because their work is excellent."
        }
    }
}
