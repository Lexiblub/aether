import Quickshell.Widgets
import QtQuick
import qs.config
import qs.utils
import qs.widgets

/** A small version of a picture, or of a wallpaper that Aether draws. */
Item {
    id: thumb
    property string file: ""
    property string drawing: ""
    property string url: Paths.url(file)
    property string caption: ""
    property bool chosen: false
    property bool marked: false
    property bool video: false
    property bool busy: false
    signal clicked()

    ClippingRectangle {
        anchors.fill: parent
        anchors.margins: 5
        radius: Appearance.rounding.normal
        color: Theme.surfaceContainerHigh
        border.width: thumb.drawing === "plain" ? 1 : 0     // it has the color of the panel
        border.color: Theme.outline

        Loader {
            anchors.fill: parent
            active: thumb.drawing !== ""
            sourceComponent: DrawnWallpaper {
                kind: thumb.drawing
            }
        }
        Image {
            anchors.fill: parent
            source: thumb.url
            sourceSize: Qt.size(320, 200)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity {
                Anim {}
            }
        }
        MaterialIcon {
            anchors.centerIn: parent
            visible: thumb.video || thumb.busy
            text: thumb.busy ? "downloading" : "play_circle"
            font.pixelSize: 34
            color: "white"
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 24
            visible: over.containsMouse
            color: "#99000000"
            StyledText {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: Text.AlignVCenter
                text: thumb.caption
                color: "white"
                font.pixelSize: Appearance.font.small
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: Appearance.rounding.normal + 2
        color: "transparent"
        border.width: thumb.chosen || thumb.marked ? 3 : 0
        border.color: thumb.chosen ? Theme.primary : Theme.outline
    }
    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: thumb.clicked()
    }
}
