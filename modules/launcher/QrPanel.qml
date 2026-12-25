import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.utils
import qs.widgets

/** A text as a QR code: the one behind "qr" in the launcher, or what you copied. */
Panel {
    id: root
    name: "qr"
    implicitWidth: 340

    property string text: Visibilities.arg

    Process {
        running: Visibilities.arg === ""
        command: ["wl-paste", "--no-newline", "--type", "text"]
        stdout: StdioCollector {
            onStreamFinished: root.text = text
        }
    }

    ColumnLayout {
        width: parent.width
        spacing: Appearance.padding.normal

        QrCode {
            id: code
            Layout.alignment: Qt.AlignHCenter
            visible: rows.length > 0
            implicitWidth: 300
            text: root.text
        }
        StyledText {
            Layout.fillWidth: true
            text: code.rows.length ? root.text : root.text ? "This text is too long for a QR code" : "You did not copy any text"
            maximumLineCount: 3
            wrapMode: Text.WrapAnywhere
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            color: Theme.overSurfaceVariant
        }
        TextButton {
            Layout.alignment: Qt.AlignHCenter
            visible: code.visible
            icon: "content_copy"
            text: "Copy the picture"
            onClicked: code.grabToImage(result => {
                const file = `${Paths.runtime}/aether-qr.png`;
                result.saveToFile(file);
                Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/png <"$1"; rm -f "$1"', "sh", file]);
                Indicator.say("content_copy", "Copied");
                Visibilities.close("qr");
            }, Qt.size(600, 600))
        }
    }
}
