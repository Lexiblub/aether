import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

RowLayout {
    id: root

    spacing: Appearance.padding.normal

    Component.onCompleted: Notes.refresh()
    Component.onDestruction: Notes.save()

    ColumnLayout {
        Layout.preferredWidth: 220
        Layout.maximumWidth: 220
        Layout.fillHeight: true
        spacing: Appearance.padding.small

        TextButton {
            Layout.fillWidth: true
            icon: "add"
            text: "New note"
            onClicked: {
                Notes.create();
                editor.forceActiveFocus();
            }
        }

        ListView {
            id: names
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            model: Notes.list
            ScrollBar.vertical: ScrollBar {}

            delegate: StyledRect {
                id: note

                required property var modelData
                readonly property bool open: Notes.current === modelData.name

                width: names.width
                height: 48
                color: open ? Theme.primaryContainer : "transparent"

                StateLayer {
                    onClicked: Notes.open(note.modelData.name)
                }

                ColumnLayout {
                    anchors.left: parent.left
                    anchors.right: bin.visible ? bin.left : parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.rightMargin: Appearance.padding.small
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: note.modelData.title
                        color: note.open ? Theme.overPrimaryContainer : Theme.overSurface
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: Qt.formatDateTime(new Date(note.modelData.at * 1000), "d MMM, HH:mm")
                        font.pixelSize: Appearance.font.small
                        color: note.open ? Theme.overPrimaryContainer : Theme.overSurfaceVariant
                    }
                }
                HoverHandler {
                    id: over
                }
                IconButton {
                    id: bin
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: over.hovered
                    icon: "delete"
                    iconSize: Appearance.font.normal
                    onClicked: Notes.remove(note.modelData.name)
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: `In ${Paths.shortenHome(Notes.folder)}`
            elide: Text.ElideMiddle
            font.pixelSize: Appearance.font.small
            color: Theme.outline
        }
    }

    StyledRect {
        Layout.fillWidth: true
        Layout.fillHeight: true
        color: Theme.raised(Theme.surfaceContainer)

        ScrollView {
            anchors.fill: parent
            anchors.margins: Appearance.padding.small
            visible: Notes.current !== ""

            TextArea {
                id: editor
                text: Notes.text
                wrapMode: TextArea.Wrap
                textFormat: TextEdit.PlainText
                selectByMouse: true
                color: Theme.overSurface
                placeholderText: "Write something…"
                placeholderTextColor: Theme.outline
                selectionColor: Theme.primaryContainer
                font.family: Appearance.font.family
                font.pixelSize: Appearance.font.normal
                background: null
                onActiveFocusChanged: ScreenKeyboard.follow(activeFocus)
                onTextChanged: {
                    if (activeFocus)
                        Notes.edit(text);
                }
            }
        }

        StyledText {
            anchors.centerIn: parent
            visible: Notes.current === ""
            text: "No notes yet"
            color: Theme.overSurfaceVariant
        }
    }
}
