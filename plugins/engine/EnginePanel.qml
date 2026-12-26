import QtQuick
import QtQuick.Layouts
import qs.config
import qs.utils
import qs.widgets

Panel {
    id: win
    required property var main
    property string filter: ""
    readonly property var fits: main.list.filter(w => w.title.toLowerCase().includes(filter.toLowerCase()))

    name: "engine"
    implicitWidth: 700
    implicitHeight: 560
    Component.onCompleted: main.look()

    ColumnLayout {
        anchors.fill: parent
        spacing: Appearance.padding.normal

        RowLayout {
            Layout.fillWidth: true
            StyledTextField {
                Layout.fillWidth: true
                focus: true
                placeholderText: "Search your wallpapers"
                onTextEdited: {
                    win.filter = text;
                    grid.positionViewAtBeginning();
                }
            }
            TextButton {
                visible: win.main.chosen !== null
                icon: "stop"
                text: "Stop"
                onClicked: win.main.stop()
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: win.fits.length === 0
            wrapMode: Text.Wrap
            text: !win.main.known ? "One moment…" : win.main.list.length ? "None is called that" : "There are none yet. Get Wallpaper Engine in Steam, and subscribe to wallpapers in its workshop."
            color: Theme.overSurfaceVariant
        }
        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 165)))
            cellHeight: cellWidth
            model: Rows {
                of: win.fits
            }

            delegate: Item {
                id: one
                required property int index
                readonly property var w: win.fits[index] ?? ({ title: "", preview: "", folder: "", kind: "" })
                readonly property bool on: win.main.chosen?.folder === w.folder
                width: grid.cellWidth
                height: grid.cellHeight

                StyledRect {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: Appearance.rounding.small
                    color: one.on ? Theme.primaryContainer : Theme.raised(Theme.surfaceContainerHigh)
                    clip: true

                    Image {
                        anchors.fill: parent
                        anchors.margins: one.on ? 4 : 0
                        source: Paths.url(one.w.preview ?? "")
                        sourceSize: Qt.size(256, 256)
                        asynchronous: true
                        cache: false
                        fillMode: Image.PreserveAspectCrop
                    }
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: title.implicitHeight + 8
                        color: Theme.alpha(Theme.surface, 0.8)
                        StyledText {
                            id: title
                            anchors.centerIn: parent
                            width: parent.width - 12
                            text: one.w.title
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignHCenter
                            font.pixelSize: Appearance.font.small
                        }
                    }
                    StateLayer {
                        radius: Appearance.rounding.small
                        onClicked: win.main.use(one.w)
                    }
                }
            }
        }
    }
}
