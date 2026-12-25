import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.utils
import qs.widgets

/** What is in the chosen file, or in something that you copied. */
StyledRect {
    id: root

    property string file: ""
    property int copy: 0            // of the history, instead of a file

    property string kind: ""        // picture, text, list or nothing
    property string facts: ""
    property string picture: ""
    property string text: ""

    radius: Appearance.rounding.normal
    color: Theme.alpha(Theme.surfaceContainerHighest, 0.5)

    onFileChanged: soon.restart()
    onCopyChanged: soon.restart()
    Component.onCompleted: soon.restart()

    Timer {
        // Not for everything that you only pass by
        id: soon
        interval: 90
        onTriggered: {
            const made = `${Paths.runtime}/aether-look-${root.copy || Qt.md5(root.file)}`;
            if (root.copy > 0)
                looking.exec(["sh", "-c", 'umask 077; [ -s "$2" ] || cliphist decode "$1" > "$2"; exec "$3" "$2" "$4"', "sh", `${root.copy}`, `${Paths.runtime}/aether-clip-${root.copy}`, `${Paths.scripts}/look-into.sh`, made]);
            else if (root.file)
                looking.exec([`${Paths.scripts}/look-into.sh`, root.file, made]);
            else
                root.kind = "";
        }
    }

    Process {
        id: looking
        stdout: StdioCollector {
            onStreamFinished: {
                const end = text.indexOf("\n");
                const [kind, facts, picture] = text.slice(0, end).split("\t");
                root.kind = kind ?? "";
                root.facts = root.copy ? (facts ?? "").replace(/, [^,]*$/, "") : facts ?? "";     // the copy is as old as this moment
                root.picture = picture ?? "";
                root.text = text.slice(end + 1).replace(/\t/g, "    ");
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Appearance.padding.normal
        spacing: Appearance.padding.small
        visible: root.kind !== ""

        ClippingRectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.kind === "picture"
            color: "transparent"
            radius: Appearance.rounding.small

            Image {
                anchors.fill: parent
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
                autoTransform: true
                sourceSize: Qt.size(720, 720)
                source: root.kind === "picture" ? `file://${root.picture.split("/").map(encodeURIComponent).join("/")}` : ""
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.kind !== "picture"
            clip: true

            StyledText {
                width: parent.width
                visible: root.kind === "text" || root.kind === "list"
                text: root.text
                wrapMode: Text.WrapAnywhere
                elide: Text.ElideNone
                font.family: root.kind === "text" ? Appearance.font.mono : Appearance.font.family
                font.pixelSize: root.kind === "text" ? Appearance.font.small - 1 : Appearance.font.small
                color: Theme.overSurfaceVariant
            }
            ColumnLayout {
                anchors.centerIn: parent
                visible: root.kind === "nothing"

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: Icons.file(root.file.split(".").pop())
                    font.pixelSize: 56
                    color: Theme.outline
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.facts
            font.pixelSize: Appearance.font.small
            color: Theme.overSurfaceVariant
        }
    }
}
