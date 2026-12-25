import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

ColumnLayout {
    spacing: Appearance.padding.large

    SettingsGroup {
        title: "ASSISTANT"

        OptionToggle {
            label: "Enable AI assistant"
            desc: "With Ollama, nothing leaves this laptop"
            checked: Config.ai.enabled
            onToggled: v => Config.ai.enabled = v
        }

        OptionChoice {
            label: "Provider"
            options: ["ollama", "anthropic", "openai"]
            names: ({ ollama: "Ollama", anthropic: "Claude", openai: "OpenAI and others" })
            current: Config.ai.provider
            onSelected: v => Config.ai.provider = v
        }

        OptionText {
            visible: Config.ai.provider === "ollama"
            label: "Address of Ollama"
            value: Config.ai.ollamaUrl
            onEdited: v => Config.ai.ollamaUrl = v || "http://127.0.0.1:11434"
        }
        OptionText {
            visible: Config.ai.provider === "openai"
            label: "Address. LM Studio, llama.cpp, vLLM, OpenRouter, Mistral and many others work, too"
            value: Config.ai.openaiUrl
            onEdited: v => Config.ai.openaiUrl = v || "https://api.openai.com/v1"
        }
        OptionSelect {
            visible: Ai.models.length > 0
            label: "Model"
            entries: Ai.models.map(m => ({ name: m, value: m }))
            current: Ai.model
            onSelected: v => Ai.setModel(v)
        }
        OptionText {
            visible: !Ai.models.length
            label: "Model"
            value: Ai.model
            onEdited: v => Ai.setModel(v)
        }
        TextButton {
            visible: Config.ai.enabled && !Ai.models.length
            icon: "list"
            text: "See which models there are"
            onClicked: Ai.lookForModels()
        }

        OptionText {
            label: "System prompt"
            value: Config.ai.systemPrompt
            onEdited: v => Config.ai.systemPrompt = v
        }
    }

    SettingsGroup {
        title: "ABOUT SELECTED TEXT"

        Note {
            text: "Select text in any window, open the launcher and choose 'Ask about the selected text', or give it a key in Settings, Shortcuts. The answer can take the place of the text. These questions of your own come first:"
        }
        OptionList {
            items: Config.ai.questions
            fields: [{ key: "name", placeholder: "Name, such as Formal", part: 0.3 }, { key: "ask", placeholder: "What the assistant is asked, such as: Write this in a formal way", part: 0.7 }]
            onEdited: list => Config.ai.questions = list
        }
    }

    SettingsGroup {
        visible: Config.ai.provider !== "ollama"
        title: "API KEY (SYSTEM KEYRING)"

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
            text: `Keys are stored in your system keyring via libsecret — never in config files, never in logs, never in process arguments. Status: ${Ai.keyPresent ? "✓ key present" : "✗ no key stored"}`
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.padding.small

            StyledTextField {
                id: keyField
                Layout.fillWidth: true
                echoMode: TextInput.Password
                placeholderText: `${Config.ai.provider} API key`
            }

            StyledRect {
                implicitWidth: saveText.implicitWidth + Appearance.padding.larger * 2
                implicitHeight: 36
                radius: Appearance.rounding.full
                color: Theme.primary

                StyledText {
                    id: saveText
                    anchors.centerIn: parent
                    text: "Save to keyring"
                    color: Theme.overPrimary
                    font.pixelSize: Appearance.font.small
                }
                StateLayer {
                    layerColor: Theme.overPrimary
                    onClicked: {
                        if (keyField.text.length > 0) {
                            Ai.storeKey(keyField.text);
                            keyField.text = "";
                        }
                    }
                }
            }

            StyledRect {
                visible: Ai.keyPresent
                implicitWidth: delText.implicitWidth + Appearance.padding.larger * 2
                implicitHeight: 36
                radius: Appearance.rounding.full
                color: Theme.alpha(Theme.error, 0.15)

                StyledText {
                    id: delText
                    anchors.centerIn: parent
                    text: "Delete"
                    color: Theme.error
                    font.pixelSize: Appearance.font.small
                }
                StateLayer {
                    layerColor: Theme.error
                    onClicked: Ai.deleteKey()
                }
            }
        }
    }
}
