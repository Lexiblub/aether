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
            desc: "Off by default. Local provider (Ollama) sends nothing off this machine."
            checked: Config.ai.enabled
            onToggled: v => Config.ai.enabled = v
        }

        OptionChoice {
            label: "Provider"
            options: ["ollama", "anthropic", "openai"]
            current: Config.ai.provider
            onSelected: v => Config.ai.provider = v
        }

        OptionText {
            visible: Config.ai.provider === "ollama"
            label: "Ollama URL"
            value: Config.ai.ollamaUrl
            onEdited: v => Config.ai.ollamaUrl = v
        }
        OptionText {
            visible: Config.ai.provider === "ollama"
            label: "Ollama model"
            value: Config.ai.ollamaModel
            onEdited: v => Config.ai.ollamaModel = v
        }
        OptionText {
            visible: Config.ai.provider === "anthropic"
            label: "Claude model"
            value: Config.ai.anthropicModel
            onEdited: v => Config.ai.anthropicModel = v
        }
        OptionText {
            visible: Config.ai.provider === "openai"
            label: "OpenAI model"
            value: Config.ai.openaiModel
            onEdited: v => Config.ai.openaiModel = v
        }

        OptionText {
            label: "System prompt"
            value: Config.ai.systemPrompt
            onEdited: v => Config.ai.systemPrompt = v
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
