import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Panel {
    id: win
    required property var main

    name: "dictionary"
    implicitWidth: 520

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            StyledTextField {
                Layout.fillWidth: true
                focus: true
                text: win.main.word
                placeholderText: "A word"
                onTextEdited: win.main.word = text
            }
            IconButton {
                visible: Speech.who !== "" && win.main.word !== ""
                icon: "volume_up"
                onClicked: Speech.say(win.main.word)
                Hint { text: "Say it" }
            }
            IconButton {
                visible: win.main.answer.length > 0
                icon: "open_in_new"
                onClicked: Apps.openWith(`https://en.wiktionary.org/wiki/${encodeURIComponent(win.main.word.trim())}`)
                Hint { text: "Open the page" }
            }
        }
        Flickable {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 480)
            visible: !win.main.busy && !win.main.problem && win.main.word !== ""
            contentHeight: list.implicitHeight
            clip: true

            ColumnLayout {
                id: list
                width: parent.width
                spacing: Appearance.padding.normal
                Repeater {
                    model: win.main.answer
                    ColumnLayout {
                        id: part
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: Appearance.padding.small
                        StyledText {
                            text: `${part.modelData.language}, ${part.modelData.kind.toLowerCase()}`
                            font.weight: 600
                            color: Theme.primary
                        }
                        Repeater {
                            model: part.modelData.meanings
                            ColumnLayout {
                                id: one
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                spacing: 0
                                StyledText {
                                    Layout.fillWidth: true
                                    text: `${one.index + 1}.  ${one.modelData.text}`
                                    wrapMode: Text.Wrap
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    Layout.leftMargin: Appearance.padding.large
                                    visible: one.modelData.example !== ""
                                    text: one.modelData.example
                                    wrapMode: Text.Wrap
                                    font.italic: true
                                    color: Theme.overSurfaceVariant
                                }
                            }
                        }
                    }
                }
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: win.main.word !== "" && (win.main.busy || win.main.problem !== "")
            text: win.main.busy ? "…" : win.main.problem
            color: Theme.overSurfaceVariant
        }
    }
}
