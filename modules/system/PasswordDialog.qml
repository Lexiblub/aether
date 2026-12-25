import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

/** "This needs your password." See services/Auth.qml. */
PanelWindow {
    id: win

    readonly property var flow: Auth.flow

    screen: Windows.screen
    color: Theme.alpha("#000000", 0.45)
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "aether-password"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function submit(): void {
        if (!flow?.isResponseRequired)
            return;
        Auth.answer(field.text);
        field.clear();
    }

    Shortcut {
        // Also while it is being checked, when the field below is off
        sequence: "Escape"
        onActivated: win.flow?.cancelAuthenticationRequest()
    }

    StyledRect {
        id: card

        anchors.centerIn: parent
        width: 420
        height: column.implicitHeight + Appearance.padding.larger * 2
        radius: Appearance.rounding.large
        color: Theme.surface
        border.width: 1
        border.color: Theme.outlineVariant

        // A wrong password shakes it
        SequentialAnimation {
            id: shake
            loops: 2
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 12; duration: 45 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -12; duration: 90 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 0; duration: 45 }
        }
        Connections {
            target: Auth
            function onAttemptsChanged(): void {
                if (Auth.attempts > 0)
                    shake.start();
            }
        }

        ColumnLayout {
            id: column
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: Appearance.padding.larger
            spacing: Appearance.padding.normal

            RowLayout {
                spacing: Appearance.padding.normal

                MaterialIcon {
                    text: "shield_person"
                    font.pixelSize: Appearance.font.huge
                    color: Theme.primary
                    fill: 1
                }
                StyledText {
                    text: "Password needed"
                    font.pixelSize: Appearance.font.larger
                    font.weight: 600
                }
            }

            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: Auth.reason
                wrapMode: Text.Wrap
                elide: Text.ElideNone
            }
            StyledText {
                Layout.fillWidth: true
                text: win.flow?.message ?? ""
                wrapMode: Text.Wrap
                elide: Text.ElideNone
                font.pixelSize: Auth.reason ? Appearance.font.small : Appearance.font.normal
                color: Auth.reason ? Theme.overSurfaceVariant : Theme.overSurface
            }

            // Whose password, if there is a choice
            Flow {
                Layout.fillWidth: true
                visible: (win.flow?.identities.length ?? 0) > 1
                spacing: Appearance.padding.small

                Repeater {
                    model: win.flow?.identities ?? []

                    TextButton {
                        required property var modelData
                        implicitHeight: 30
                        icon: modelData.isGroup ? "group" : "person"
                        kind: win.flow?.selectedIdentity === modelData ? "tonal" : "plain"
                        text: modelData.displayName || modelData.string
                        onClicked: win.flow.selectedIdentity = modelData
                    }
                }
            }

            StyledTextField {
                id: field
                Layout.fillWidth: true
                focus: true
                enabled: win.flow?.isResponseRequired ?? false
                echoMode: win.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                placeholderText: (win.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                onAccepted: win.submit()
                onEnabledChanged: {
                    if (enabled)
                        forceActiveFocus();
                }
            }

            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: win.flow?.supplementaryMessage || (Auth.attempts > 0 ? "That was not right. Try again." : "")
                wrapMode: Text.Wrap
                elide: Text.ElideNone
                color: win.flow?.supplementaryIsError || Auth.attempts > 0 ? Theme.error : Theme.overSurfaceVariant
                font.pixelSize: Appearance.font.small
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                StyledText {
                    // What exactly the program wants to do, in polkit's words
                    Layout.fillWidth: true
                    text: win.flow?.actionId ?? ""
                    elide: Text.ElideMiddle
                    font.pixelSize: Appearance.font.small
                    color: Theme.outline
                }
                TextButton {
                    kind: "plain"
                    text: "Cancel"
                    onClicked: win.flow?.cancelAuthenticationRequest()
                }
                TextButton {
                    kind: "filled"
                    text: "Allow"
                    enabled: win.flow?.isResponseRequired ?? false
                    onClicked: win.submit()
                }
            }
        }
    }
}
