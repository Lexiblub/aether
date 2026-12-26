import QtQuick
import QtQuick.Layouts
import qs.config
import qs.widgets

Panel {
    id: win
    required property var main

    name: "services"
    implicitWidth: 560

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        StyledTextField {
            Layout.fillWidth: true
            focus: true
            text: win.main.filter
            placeholderText: "Search all services"
            onTextEdited: {
                win.main.filter = text;
                view.positionViewAtBeginning();
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Repeater {
                model: [{ id: "running", name: "Running" }, { id: "failed", name: `Failed: ${win.main.failed}` }, { id: "all", name: "All" }]
                TextButton {
                    required property var modelData
                    kind: win.main.view === modelData.id && !win.main.filter ? "filled" : "tonal"
                    enabled: !win.main.filter
                    text: modelData.name
                    onClicked: {
                        win.main.view = modelData.id;
                        view.positionViewAtBeginning();
                    }
                }
            }
            Item {
                Layout.fillWidth: true
            }
            IconButton {
                icon: "sync"
                onClicked: win.main.look()
                Hint { text: "Look again" }
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: view.count === 0
            text: !win.main.known ? "One moment…" : win.main.filter ? "No service is called that" : win.main.view === "failed" ? "Everything works" : "Nothing runs"
            color: Theme.overSurfaceVariant
        }
        ListView {
            id: view
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 460)
            clip: true
            model: Rows {
                of: win.main.visibleOnes
            }

            delegate: Item {
                id: row
                required property int index
                readonly property var one: win.main.visibleOnes[index] ?? ({ id: "", unit: "", about: "", state: "off", start: "" })

                width: view.width
                implicitHeight: 48

                StateLayer {
                    radius: Appearance.rounding.small
                    onClicked: menu.open(row, win.main.choices(row.one))
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.rightMargin: Appearance.padding.normal
                    spacing: Appearance.padding.normal

                    Rectangle {
                        implicitWidth: 10
                        implicitHeight: 10
                        radius: 5
                        color: row.one.state === "failed" ? Theme.error : row.one.state === "running" ? Theme.primary : "transparent"
                        border.width: row.one.state === "off" || row.one.state === "done" ? 1.5 : 0
                        border.color: Theme.outline
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        StyledText {
                            Layout.fillWidth: true
                            text: win.main.shortName(row.one)
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: win.main.working === row.one.id ? "One moment…" : row.one.about
                            elide: Text.ElideRight
                            color: Theme.overSurfaceVariant
                            font.pixelSize: Appearance.font.small
                        }
                    }
                    StyledText {
                        text: [({ failed: "Failed", running: "", done: "Done", off: "Off" })[row.one.state], row.one.user ? "Yours" : ""].filter(t => t).join(", ")
                        color: row.one.state === "failed" ? Theme.error : Theme.overSurfaceVariant
                        font.pixelSize: Appearance.font.small
                    }
                }
            }
        }
    }
    ContextMenu {
        id: menu
    }
}
