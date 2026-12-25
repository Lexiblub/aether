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
        Speech.look();
        if (Visibilities.arg)
            Ai.send(Visibilities.arg);  // a question from the launcher
    }

    readonly property string language: Qt.locale().nativeLanguageName || "English"
    // Questions that fit what you selected. The answers of most of them can replace it
    readonly property var questions: Ai.picture ? [
        { name: "What is this?", ask: "What does this picture show? Explain it briefly." },
        { name: "Copy the text", ask: "Write down all text in this picture, and nothing else." },
        { name: "Solve it", ask: "Answer or solve what this picture asks, step by step." },
        { name: "Translate", ask: `Translate the text in this picture into ${language}.` }
    ] : [
        ...Config.ai.questions,
        { name: "Explain", ask: "Explain this in simple words." },
        { name: "Summarize", ask: "Summarize this in a few sentences, in its language." },
        { name: "Correct", ask: "Correct the spelling and the grammar. Leave everything else as it is. Answer only with the text." },
        { name: "Improve", ask: "Write this better, in the same language and with the same meaning. Answer only with the text." },
        { name: "Shorten", ask: "Make this shorter, in the same language. Answer only with the text." },
        { name: "Translate", ask: `Translate this into ${language}. Answer only with the translation.` },
        { name: "Reply", ask: "Write a short and friendly reply to this message, in its language. Answer only with the reply." }
    ]

    /**
     * Markdown as Text can handle it. HTML makes Text drop everything that follows, and
     * pictures would be loaded from the web. Links are unreadable on a dark background
     * and cannot be clicked, so they become addresses. Code stays as it is.
     */
    function markdown(text: string): string {
        text = text.replace(/^<think>[^]*?(<\/think>\s*|$)/, "");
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
        active: win.visible && Visibilities.clicksClose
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
                        id: modelName
                        property bool choosing: false
                        text: `${Ai.model}  ▾`
                        font.pixelSize: Appearance.font.small
                        color: Theme.overSurfaceVariant

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            enabled: Config.ai.enabled
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                modelName.choosing = true;
                                Ai.lookForModels();
                            }
                        }
                        Hint { text: "Choose another model" }
                        ContextMenu {
                            id: modelMenu
                            side: Edges.Bottom
                        }
                        Connections {
                            target: Ai
                            function onModelsChanged(): void {
                                if (!modelName.choosing)
                                    return;
                                modelName.choosing = false;
                                if (Ai.models.length)
                                    modelMenu.open(modelName, Ai.models.map(m => ({ name: m, checked: m === Ai.model, run: () => Ai.setModel(m) })));
                                else
                                    Ai.error = `${Ai.host} does not say which models there are.`;
                            }
                        }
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
                        text: Ai.isLocal ? "local" : Ai.host
                        font.pixelSize: Appearance.font.small
                        color: Ai.isLocal ? Theme.overSecondaryContainer : Theme.overTertiary
                    }
                }

                IconButton {
                    visible: Ai.messages.length > 0
                    icon: "note_add"
                    onClicked: {
                        Notes.create();
                        Notes.edit(Ai.messages.map(m => m.role === "user" ? `> ${m.content.replace(/\n/g, "\n> ")}` : m.content).join("\n\n"));
                        Notes.save();
                        Indicator.say("note_add", "Saved as a note");
                    }
                    Hint { text: "Keep this as a note" }
                }
                IconButton {
                    icon: "mop"
                    onClicked: Ai.clear()
                    Hint { text: "Start over" }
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
                // Only their numbers, so that a new word does not build all of them again
                model: ScriptModel {
                    values: Ai.messages.map((m, i) => i)
                }
                // It stays at the end, until you scroll up
                property bool follows: true
                function follow(): void {
                    if (follows)
                        positionViewAtEnd();
                }
                onMovementEnded: follows = atYEnd
                onCountChanged: {
                    follows = true;
                    follow();
                }
                onContentHeightChanged: Qt.callLater(follow)
                onHeightChanged: Qt.callLater(follow)

                delegate: Item {
                    id: bubbleWrap

                    required property int index
                    readonly property var modelData: Ai.messages[index] ?? ({ role: "", content: "" })

                    readonly property bool user: modelData.role === "user"
                    readonly property bool done: !user && modelData.content !== "" && !(Ai.busy && index === Ai.messages.length - 1)
                    width: list.width
                    implicitHeight: bubble.implicitHeight + (done ? tools.implicitHeight : 0)

                    RowLayout {
                        id: tools
                        anchors.bottom: parent.bottom
                        visible: bubbleWrap.done
                        spacing: 0

                        component Tool: IconButton {
                            property string hint
                            iconSize: Appearance.font.normal
                            iconColor: Theme.overSurfaceVariant
                            Hint { text: parent.hint }
                        }

                        Tool {
                            icon: "content_copy"
                            hint: "Copy"
                            onClicked: {
                                Apps.copy(bubbleWrap.modelData.content);
                                Indicator.say("content_copy", "Copied");
                            }
                        }
                        Tool {
                            icon: "input"
                            hint: "Put it into the window, in place of what is selected there"
                            onClicked: {
                                Visibilities.close("assistant");
                                Apps.insert(bubbleWrap.modelData.content);
                            }
                        }
                        Tool {
                            visible: Speech.who !== ""
                            icon: Speech.speaking ? "stop_circle" : "volume_up"
                            hint: Speech.speaking ? "Stop" : "Read it aloud"
                            onClicked: Speech.speaking ? Speech.stop() : Speech.say(bubbleWrap.modelData.content)
                        }
                    }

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
                            text: (bubbleWrap.modelData.data ? "🖼  " : "") + win.markdown(bubbleWrap.modelData.shown ?? bubbleWrap.modelData.content) || (Ai.busy ? "…" : "")
                            wrapMode: Text.Wrap
                            textFormat: Text.MarkdownText
                            color: bubbleWrap.user ? Theme.overPrimaryContainer : Theme.overSurface
                        }
                    }
                }
            }

            // ----- warnings -----
            StyledRect {
                visible: Config.ai.enabled && Ai.needsKey && !Ai.keyPresent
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

            // ----- what the question is about -----
            StyledRect {
                visible: Config.ai.enabled && (Ai.about !== "" || Ai.picture !== "")
                Layout.fillWidth: true
                implicitHeight: subject.implicitHeight + Appearance.padding.normal * 2
                radius: Appearance.rounding.normal
                color: Theme.surfaceContainerHigh

                ColumnLayout {
                    id: subject
                    anchors.fill: parent
                    anchors.margins: Appearance.padding.normal
                    spacing: Appearance.padding.small

                    RowLayout {
                        Layout.fillWidth: true

                        StyledText {
                            Layout.fillWidth: true
                            visible: !Ai.picture
                            text: Ai.about
                            maximumLineCount: 4
                            wrapMode: Text.Wrap
                            font.pixelSize: Appearance.font.small
                            color: Theme.overSurfaceVariant
                        }
                        Image {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 110
                            visible: Ai.picture !== ""
                            fillMode: Image.PreserveAspectFit
                            horizontalAlignment: Image.AlignLeft
                            cache: false
                            source: Ai.picture ? `file://${Ai.picture}` : ""
                        }
                        IconButton {
                            Layout.alignment: Qt.AlignTop
                            icon: "close"
                            iconSize: Appearance.font.normal
                            onClicked: Ai.about = Ai.picture = ""
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        spacing: Appearance.padding.small

                        Repeater {
                            model: win.questions

                            TextButton {
                                required property var modelData
                                implicitHeight: 28
                                text: modelData.name ?? ""
                                onClicked: Ai.send(modelData.ask ?? modelData.name)
                            }
                        }
                    }
                }
            }

            // ----- input -----
            RowLayout {
                visible: Config.ai.enabled
                Layout.fillWidth: true
                spacing: Appearance.padding.small

                StyledTextField {
                    id: input
                    Layout.fillWidth: true
                    placeholderText: Ai.isLocal ? "Ask on this laptop" : `Ask ${Ai.host}`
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
