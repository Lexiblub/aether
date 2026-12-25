import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

PanelWindow {
    id: win

    visible: Visibilities.current === "assistant"
    color: "transparent"
    WlrLayershell.namespace: "aether-assistant"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Normal
    anchors.top: true
    anchors.bottom: true
    anchors.right: true
    margins.top: Appearance.padding.normal
    margins.bottom: Appearance.padding.normal
    margins.right: Appearance.padding.normal
    implicitWidth: 440

    onVisibleChanged: {
        if (visible)
            opened();
    }
    Component.onCompleted: {
        if (visible)
            opened();
    }

    function opened(): void {
        input.forceActiveFocus();
        if (Visibilities.arg)
            Ai.send(Visibilities.arg);  // a question from the launcher
    }

    /**
     * Markdown as Text can handle it. HTML makes Text drop everything that follows, and
     * pictures would be loaded from the web. Links are unreadable on a dark background
     * and cannot be clicked, so they become addresses. Code stays as it is.
     */
    function markdown(text: string): string {
        const special = /(```[^]*?(?:```|$)|`[^`\n]+`)|!?\[([^\]\n]*)\]\((\S+?)\)|https?:\/\/[^\s<>)\]]+|!\[|</g;
        return text.replace(special, (found, code, label, address) => {
            if (code) return code;
            if (address) return `${label} (\`${address}\`)`;
            if (found === "<") return "&lt;";
            return found === "![" ? "!\u200b[" : `\`${found}\``;
        });
    }

    HyprlandFocusGrab {
        windows: [win, ...ScreenKeyboard.windows]
        active: win.visible
        onCleared: Visibilities.close("assistant")
    }

    Shortcut {
        sequence: "Escape"
        onActivated: Visibilities.close("assistant")
    }

    StyledRect {
        anchors.fill: parent
        color: Theme.panel(Theme.surface)
        radius: Appearance.rounding.large
        border.width: 1
        border.color: Theme.outlineVariant

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Appearance.padding.large
            spacing: Appearance.padding.normal

            // ----- header -----
            RowLayout {
                Layout.fillWidth: true
                spacing: Appearance.padding.normal

                MaterialIcon {
                    text: "smart_toy"
                    color: Theme.primary
                    fill: 1
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: "Assistant"
                        font.weight: 600
                        font.pixelSize: Appearance.font.large
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: Ai.model
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant
                    }
                }

                // Privacy badge: always visible so it's obvious where text goes
                StyledRect {
                    implicitWidth: badgeText.implicitWidth + Appearance.padding.large
                    implicitHeight: 24
                    radius: Appearance.rounding.full
                    color: Ai.isLocal ? Theme.secondaryContainer : Theme.tertiary

                    StyledText {
                        id: badgeText
                        anchors.centerIn: parent
                        text: Ai.isLocal ? "local" : "cloud"
                        font.pixelSize: Appearance.font.small
                        color: Ai.isLocal ? Theme.overSecondaryContainer : Theme.overTertiary
                    }
                }

                IconButton {
                    icon: "mop"
                    onClicked: Ai.clear()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.outlineVariant
            }

            // ----- disabled state -----
            ColumnLayout {
                visible: !Config.ai.enabled
                Layout.alignment: Qt.AlignHCenter
                Layout.fillHeight: true
                spacing: Appearance.padding.normal

                Item { Layout.fillHeight: true }

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: "smart_toy"
                    font.pixelSize: 48
                    color: Theme.outline
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: 320
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: "The assistant is off by default — nothing leaves this machine until you turn it on. Local mode (Ollama) keeps it that way even when enabled."
                    color: Theme.overSurfaceVariant
                }
                StyledRect {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: enableText.implicitWidth + Appearance.padding.larger * 2
                    implicitHeight: 40
                    radius: Appearance.rounding.full
                    color: Theme.primary

                    StyledText {
                        id: enableText
                        anchors.centerIn: parent
                        text: "Enable assistant"
                        color: Theme.overPrimary
                        font.weight: 600
                    }
                    StateLayer {
                        layerColor: Theme.overPrimary
                        onClicked: {
                            Config.ai.enabled = true;
                            Config.save();
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }

            // ----- chat -----
            ListView {
                id: list
                visible: Config.ai.enabled
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Appearance.padding.normal
                model: Ai.messages
                onCountChanged: positionViewAtEnd()

                delegate: Item {
                    id: bubbleWrap

                    required property var modelData

                    readonly property bool user: modelData.role === "user"
                    width: list.width
                    implicitHeight: bubble.implicitHeight

                    StyledRect {
                        id: bubble
                        anchors.right: bubbleWrap.user ? parent.right : undefined
                        anchors.left: bubbleWrap.user ? undefined : parent.left
                        width: Math.min(bubbleText.implicitWidth + Appearance.padding.large * 2, list.width * 0.85)
                        implicitHeight: bubbleText.implicitHeight + Appearance.padding.normal * 2
                        radius: Appearance.rounding.large
                        color: bubbleWrap.user ? Theme.primaryContainer : Theme.surfaceContainerHigh

                        StyledText {
                            id: bubbleText
                            anchors.fill: parent
                            anchors.margins: Appearance.padding.normal
                            anchors.leftMargin: Appearance.padding.large
                            anchors.rightMargin: Appearance.padding.large
                            text: win.markdown(bubbleWrap.modelData.content) || (Ai.busy ? "…" : "")
                            wrapMode: Text.Wrap
                            textFormat: Text.MarkdownText
                            color: bubbleWrap.user ? Theme.overPrimaryContainer : Theme.overSurface
                        }
                    }
                }
            }

            // ----- warnings -----
            StyledRect {
                visible: Config.ai.enabled && !Ai.isLocal && !Ai.keyPresent
                Layout.fillWidth: true
                implicitHeight: keyWarn.implicitHeight + Appearance.padding.normal * 2
                radius: Appearance.rounding.normal
                color: Theme.alpha(Theme.error, 0.15)

                StyledText {
                    id: keyWarn
                    anchors.fill: parent
                    anchors.margins: Appearance.padding.normal
                    wrapMode: Text.Wrap
                    text: `No ${Ai.provider} API key in the keyring. Add one in Settings → AI (stored via libsecret, never on disk).`
                    color: Theme.error
                    font.pixelSize: Appearance.font.small
                }
            }

            StyledText {
                visible: Ai.error.length > 0
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: Ai.error
                color: Theme.error
                font.pixelSize: Appearance.font.small
            }

            // ----- input -----
            RowLayout {
                visible: Config.ai.enabled
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                StyledTextField {
                    id: input
                    Layout.fillWidth: true
                    placeholderText: Ai.isLocal ? "Ask locally..." : "Ask (sent to cloud)..."
                    enabled: !Ai.busy
                    onAccepted: {
                        Ai.send(text);
                        text = "";
                    }
                }

                IconButton {
                    icon: Ai.busy ? "stop" : "send"
                    active: true
                    onClicked: {
                        if (Ai.busy) {
                            Ai.stop();
                        } else {
                            Ai.send(input.text);
                            input.text = "";
                        }
                    }
                }
            }
        }
    }
}
