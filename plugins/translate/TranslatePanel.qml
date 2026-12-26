import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.widgets

Panel {
    id: win
    required property var main

    readonly property var languages: ({ en: "English", de: "German", fr: "French", es: "Spanish", it: "Italian", pt: "Portuguese", nl: "Dutch", pl: "Polish", uk: "Ukrainian", ru: "Russian", tr: "Turkish", ar: "Arabic", hi: "Hindi", "zh-CN": "Chinese", ja: "Japanese", ko: "Korean" })

    name: "translate"
    implicitWidth: Math.min(560, (screen?.width ?? 600) * 0.94)

    component Words: ScrollView {
        id: words
        property alias text: area.text
        property alias placeholder: area.placeholderText
        property alias fixed: area.readOnly
        property alias area: area
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(90, Math.min(220, area.implicitHeight))

        TextArea {
            id: area
            wrapMode: TextArea.Wrap
            textFormat: TextEdit.PlainText
            selectByMouse: true
            color: Theme.overSurface
            placeholderTextColor: Theme.overSurfaceVariant
            font.family: Appearance.font.family
            font.pixelSize: Appearance.font.large
            onActiveFocusChanged: ScreenKeyboard.follow(activeFocus && !readOnly)
            Keys.onEscapePressed: Visibilities.close("translate")
            background: Rectangle {
                radius: Appearance.rounding.normal
                color: Theme.raised(words.fixed ? Theme.surfaceContainer : Theme.surfaceContainerHigh)
            }
        }
    }

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        Words {
            id: from
            placeholder: "Type or paste a text"
            text: win.main.what
            Component.onCompleted: {
                area.forceActiveFocus();
                area.cursorPosition = area.length;
            }
            area.onTextChanged: win.main.what = area.text
        }
        Flow {
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: Object.keys(win.languages)
                TextButton {
                    required property string modelData
                    readonly property bool chosen: (win.main.to || win.main.own).slice(0, 2) === modelData.slice(0, 2)
                    implicitHeight: 28
                    kind: chosen ? "tonal" : "plain"
                    text: win.languages[modelData]
                    onClicked: win.main.to = modelData
                }
            }
        }
        Words {
            fixed: true
            text: win.main.what.trim() ? win.main.busy ? "…" : win.main.answer || "No translation" : ""
        }
        RowLayout {
            visible: win.main.what.trim() !== "" && !win.main.busy && win.main.answer !== ""
            spacing: Appearance.padding.small
            TextButton {
                kind: "filled"
                icon: "content_copy"
                text: "Copy"
                onClicked: {
                    Apps.copy(win.main.answer);
                    Visibilities.close("translate");
                }
            }
            TextButton {
                icon: "input"
                text: "Put it in the window"
                onClicked: {
                    Visibilities.close("translate");
                    Apps.insert(win.main.answer);
                }
            }
            TextButton {
                kind: "plain"
                icon: "swap_vert"
                text: "Translate it back"
                onClicked: win.main.what = win.main.answer
            }
        }
    }
}
